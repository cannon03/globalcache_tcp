import 'dart:async';
import 'dart:io';

import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/sensor/sensor_state.dart';
import 'package:globalcache_tcp/src/transport/gc_datagram_socket.dart';

/// UDP listener for sensor change-notification datagrams (Appendix C).
///
/// Incoming datagrams use the same `state,<module>:<port>,<state>` format as
/// the Sensor class `getstate` response.
class SensorNotifyUdpListener {
  SensorNotifyUdpListener({
    GcDatagramSocket? socket,
    this.reuseAddress = true,
    this.reusePort = false,
  }) : _socket = socket ?? createDatagramSocket();

  final GcDatagramSocket _socket;
  final bool reuseAddress;
  final bool reusePort;

  final _controller = StreamController<StateChange>.broadcast();
  StreamSubscription<Datagram>? _subscription;
  var _boundPort = 0;

  /// Stream of decoded sensor state changes from UDP datagrams.
  Stream<StateChange> get changes => _controller.stream;

  /// Whether the listener is currently bound.
  bool get isListening => _subscription != null;

  /// UDP port the socket is bound to (`0` if not listening).
  int get port => _boundPort;

  /// Binds to [port] on all interfaces and begins listening.
  Future<void> listen(int port) async {
    await stop();
    await _socket.bind(
      InternetAddress.anyIPv4,
      port,
      reuseAddress: reuseAddress,
      reusePort: reusePort,
    );
    _boundPort = port;
    _subscription = _socket.datagrams.listen(_onDatagram);
  }

  void _onDatagram(Datagram datagram) {
    final payload = String.fromCharCodes(datagram.data).trim();
    final change = StateChange.tryParse(payload);
    if (change != null && !_controller.isClosed) {
      _controller.add(change);
    }
  }

  /// Decodes a raw datagram payload into [SensorState], if valid.
  static SensorState? decodePayload(String payload) {
    return SensorState.tryParseLine(payload);
  }

  /// Stops listening and closes the socket.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    await _socket.close();
    _boundPort = 0;
  }

  /// Releases resources.
  Future<void> dispose() async {
    await stop();
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
