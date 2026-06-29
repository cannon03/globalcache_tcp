import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:globalcache_tcp/src/transport/gc_datagram_socket.dart';

/// Scriptable in-memory UDP socket for unit tests.
class FakeUdpSocket implements GcDatagramSocket {
  FakeUdpSocket({this.boundPort = 9131});

  final StreamController<Datagram> _controller =
      StreamController<Datagram>.broadcast(sync: true);
  var _closed = false;
  int boundPort;

  @override
  bool get isBound => !_closed;

  @override
  int get port => boundPort;

  @override
  Stream<Datagram> get datagrams => _controller.stream;

  @override
  Future<void> bind(
    InternetAddress address,
    int port, {
    bool reuseAddress = true,
    bool reusePort = false,
  }) async {
    boundPort = port;
  }

  /// Simulates an incoming UDP datagram.
  void simulateDatagram(
    String payload, {
    InternetAddress? address,
    int port = 9131,
  }) {
    if (_closed) {
      throw StateError('FakeUdpSocket is closed');
    }
    _controller.add(
      Datagram(
        Uint8List.fromList(payload.codeUnits),
        address ?? InternetAddress('192.168.1.70'),
        port,
      ),
    );
  }

  @override
  Future<void> close() async {
    _closed = true;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
