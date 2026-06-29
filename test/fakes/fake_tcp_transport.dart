import 'dart:async';

import 'package:globalcache_tcp/src/transport/gc_transport.dart';
import 'package:globalcache_tcp/src/transport/line_codec.dart';

/// Scriptable in-memory transport for unit tests.
class FakeTcpTransport implements GcTransport {
  FakeTcpTransport({LineCodec? codec}) : _codec = codec ?? const LineCodec();

  final LineCodec _codec;
  final StreamController<String> _incoming =
      StreamController<String>.broadcast(sync: true);
  final List<String> written = [];
  var _connected = false;

  /// When set, invoked for each [writeLine] call.
  void Function(String line)? onWrite;

  @override
  bool get isConnected => _connected;

  @override
  Stream<String> get lines => _incoming.stream;

  @override
  Future<void> connect(String host, {int port = 4998}) async {
    _connected = true;
  }

  @override
  void writeLine(String line) {
    if (!_connected) {
      throw StateError('Transport not connected');
    }
    written.add(line);
    onWrite?.call(line);
  }

  /// Simulates the device sending a line to the client.
  void simulateIncoming(String line) {
    _incoming.add(line);
  }

  /// Simulates raw bytes from the device (CR-framed).
  void simulateIncomingBytes(List<int> bytes) {
    for (final line in _codec.decode(bytes)) {
      _incoming.add(line);
    }
  }

  @override
  Future<void> close() async {
    _connected = false;
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }
}
