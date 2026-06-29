import 'dart:async';
import 'dart:io';

import 'package:globalcache_tcp/src/discovery/beacon_message.dart';
import 'package:globalcache_tcp/src/discovery/clock.dart';
import 'package:globalcache_tcp/src/discovery/discovered_device.dart';
import 'package:globalcache_tcp/src/transport/gc_datagram_socket.dart';
import 'package:meta/meta.dart';

/// AMXB multicast group (Phase 10).
const beaconMulticastAddress = '239.255.250.250';

/// AMXB UDP port (Phase 10).
const beaconPort = 9131;

/// Default stale timeout — comfortably above the documented 10–60s beacon interval.
const defaultBeaconStaleTimeout = Duration(seconds: 90);

/// Interval between stale-device sweeps while listening.
const _staleSweepInterval = Duration(seconds: 10);

/// Listens for AMXB UDP beacons and tracks devices on the network.
class BeaconListener {
  BeaconListener({
    Clock? clock,
    Duration staleTimeout = defaultBeaconStaleTimeout,
    GcDatagramSocket? socket,
    NetworkInterface? networkInterface,
    Future<GcDatagramSocket> Function({
      required InternetAddress multicastGroup,
      required int port,
      NetworkInterface? networkInterface,
    })? socketFactory,
    void Function(String message)? onMalformedDatagram,
  })  : _clock = clock ?? const SystemClock(),
        _staleTimeout = staleTimeout,
        _networkInterface = networkInterface,
        _socketFactory = socketFactory ?? IoGcDatagramSocket.bindMulticast,
        _onMalformedDatagram = onMalformedDatagram,
        _socket = socket;

  final Clock _clock;
  final Duration _staleTimeout;
  final NetworkInterface? _networkInterface;
  final Future<GcDatagramSocket> Function({
    required InternetAddress multicastGroup,
    required int port,
    NetworkInterface? networkInterface,
  }) _socketFactory;
  final void Function(String message)? _onMalformedDatagram;

  GcDatagramSocket? _socket;
  StreamSubscription<Datagram>? _datagramSubscription;
  Timer? _staleTimer;

  final _beaconController = StreamController<BeaconMessage>.broadcast();
  final _eventController = StreamController<DiscoveryEvent>.broadcast();
  final Map<String, DiscoveredDevice> _devicesByUuid = {};

  /// Every successfully parsed beacon (malformed datagrams are dropped).
  Stream<BeaconMessage> get beacons => _beaconController.stream;

  /// De-duplicated device lifecycle events keyed by UUID.
  Stream<DiscoveryEvent> get events => _eventController.stream;

  /// Currently known devices keyed by UUID.
  Map<String, DiscoveredDevice> get devices => Map.unmodifiable(_devicesByUuid);

  bool get isListening => _datagramSubscription != null;

  /// Starts listening for AMXB beacons.
  Future<void> start() async {
    if (isListening) return;

    _socket ??= await _socketFactory(
      multicastGroup: InternetAddress(beaconMulticastAddress),
      port: beaconPort,
      networkInterface: _networkInterface,
    );

    _datagramSubscription = _socket!.datagrams.listen(_onDatagram);
    _staleTimer ??= Timer.periodic(_staleSweepInterval, (_) => checkStale());
  }

  void _onDatagram(Datagram datagram) {
    final payload = String.fromCharCodes(datagram.data);
    final beacon = BeaconMessage.tryParse(payload);
    if (beacon == null) {
      _onMalformedDatagram?.call(payload);
      return;
    }

    if (!_beaconController.isClosed) {
      _beaconController.add(beacon);
    }

    _trackDevice(beacon, datagram.address);
  }

  void _trackDevice(BeaconMessage beacon, InternetAddress sender) {
    final now = _clock.now();
    final incoming = DiscoveredDevice.fromBeacon(beacon, sender, seenAt: now);
    final existing = _devicesByUuid[incoming.uuid];

    if (existing == null) {
      _devicesByUuid[incoming.uuid] = incoming;
      _emit(DiscoveryEventType.added, incoming);
      return;
    }

    final updated = existing.copyWith(
      ipAddress: incoming.ipAddress,
      model: incoming.model,
      productFamily: incoming.productFamily,
      configUrl: incoming.configUrl,
      macAddress: incoming.macAddress,
      lastSeen: now,
      configUrlMismatch: incoming.configUrlMismatch,
      make: incoming.make,
      revision: incoming.revision,
      configName: incoming.configName,
    );
    _devicesByUuid[incoming.uuid] = updated;
    _emit(DiscoveryEventType.updated, updated);
  }

  /// Removes devices that have not been seen within [_staleTimeout].
  ///
  /// Called automatically while listening; tests may call this directly after
  /// advancing an injectable [Clock].
  @visibleForTesting
  void checkStale() {
    final now = _clock.now();
    final lostUuids = <String>[];

    for (final entry in _devicesByUuid.entries) {
      if (now.difference(entry.value.lastSeen) > _staleTimeout) {
        lostUuids.add(entry.key);
      }
    }

    for (final uuid in lostUuids) {
      final device = _devicesByUuid.remove(uuid)!;
      _emit(DiscoveryEventType.lost, device);
    }
  }

  void _emit(DiscoveryEventType type, DiscoveredDevice device) {
    if (!_eventController.isClosed) {
      _eventController.add(DiscoveryEvent(type: type, device: device));
    }
  }

  /// Stops listening and releases the UDP socket.
  Future<void> stop() async {
    await _datagramSubscription?.cancel();
    _datagramSubscription = null;
    _staleTimer?.cancel();
    _staleTimer = null;
    if (_socket != null) {
      await _socket!.close();
      _socket = null;
    }
  }

  /// Stops listening and closes event streams.
  Future<void> dispose() async {
    await stop();
    _devicesByUuid.clear();
    if (!_beaconController.isClosed) {
      await _beaconController.close();
    }
    if (!_eventController.isClosed) {
      await _eventController.close();
    }
  }
}
