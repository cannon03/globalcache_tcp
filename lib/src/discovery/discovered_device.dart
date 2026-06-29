import 'dart:io';

import 'package:globalcache_tcp/src/discovery/beacon_message.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:meta/meta.dart';

/// A Global Caché device observed on the network via AMXB discovery.
@immutable
class DiscoveredDevice {
  const DiscoveredDevice({
    required this.uuid,
    required this.ipAddress,
    required this.model,
    required this.productFamily,
    required this.configUrl,
    required this.firstSeen,
    required this.lastSeen,
    this.macAddress,
    this.configUrlMismatch = false,
    this.make = '',
    this.revision = '',
    this.configName = '',
  });

  final String uuid;
  final InternetAddress ipAddress;
  final String model;
  final ProductFamily productFamily;
  final Uri configUrl;
  final MacAddress? macAddress;
  final DateTime firstSeen;
  final DateTime lastSeen;

  /// `true` when [configUrl] host disagrees with [ipAddress].
  final bool configUrlMismatch;

  final String make;
  final String revision;
  final String configName;

  DiscoveredDevice copyWith({
    InternetAddress? ipAddress,
    String? model,
    ProductFamily? productFamily,
    Uri? configUrl,
    MacAddress? macAddress,
    DateTime? firstSeen,
    DateTime? lastSeen,
    bool? configUrlMismatch,
    String? make,
    String? revision,
    String? configName,
  }) {
    return DiscoveredDevice(
      uuid: uuid,
      ipAddress: ipAddress ?? this.ipAddress,
      model: model ?? this.model,
      productFamily: productFamily ?? this.productFamily,
      configUrl: configUrl ?? this.configUrl,
      macAddress: macAddress ?? this.macAddress,
      firstSeen: firstSeen ?? this.firstSeen,
      lastSeen: lastSeen ?? this.lastSeen,
      configUrlMismatch: configUrlMismatch ?? this.configUrlMismatch,
      make: make ?? this.make,
      revision: revision ?? this.revision,
      configName: configName ?? this.configName,
    );
  }

  /// Builds a [DiscoveredDevice] from a parsed [beacon] and packet source.
  factory DiscoveredDevice.fromBeacon(
    BeaconMessage beacon,
    InternetAddress senderAddress, {
    required DateTime seenAt,
  }) {
    final configHost = beacon.configUrl.host;
    final packetHost = senderAddress.address;
    final preferPacket = configHost.isEmpty || configHost != packetHost;
    final ip = preferPacket ? senderAddress : InternetAddress(configHost);

    return DiscoveredDevice(
      uuid: beacon.uuid,
      ipAddress: ip,
      model: beacon.model,
      productFamily: beacon.productFamily,
      configUrl: beacon.configUrl,
      macAddress: beacon.macAddress,
      firstSeen: seenAt,
      lastSeen: seenAt,
      configUrlMismatch: configHost.isNotEmpty && configHost != packetHost,
      make: beacon.make,
      revision: beacon.revision,
      configName: beacon.configName,
    );
  }

  @override
  String toString() =>
      'DiscoveredDevice(uuid=$uuid, ip=${ipAddress.address}, model=$model)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiscoveredDevice &&
          uuid == other.uuid &&
          ipAddress.address == other.ipAddress.address &&
          model == other.model &&
          productFamily == other.productFamily &&
          configUrl == other.configUrl &&
          macAddress == other.macAddress &&
          firstSeen == other.firstSeen &&
          lastSeen == other.lastSeen &&
          configUrlMismatch == other.configUrlMismatch;

  @override
  int get hashCode => Object.hash(
        uuid,
        ipAddress.address,
        model,
        productFamily,
        configUrl,
        macAddress,
        firstSeen,
        lastSeen,
        configUrlMismatch,
      );
}

/// Lifecycle event for a tracked [DiscoveredDevice].
enum DiscoveryEventType {
  added,
  updated,
  lost,
}

/// Added, updated, or lost discovery notification.
@immutable
class DiscoveryEvent {
  const DiscoveryEvent({
    required this.type,
    required this.device,
  });

  final DiscoveryEventType type;
  final DiscoveredDevice device;

  @override
  String toString() => 'DiscoveryEvent($type, $device)';
}
