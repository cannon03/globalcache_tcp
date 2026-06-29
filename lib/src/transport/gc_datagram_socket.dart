import 'dart:async';
import 'dart:io';

/// Injectable UDP datagram socket (discovery + sensor notify).
abstract class GcDatagramSocket {
  bool get isBound;
  int get port;
  Stream<Datagram> get datagrams;

  Future<void> bind(
    InternetAddress address,
    int port, {
    bool reuseAddress = true,
    bool reusePort = false,
  });

  Future<void> close();
}

/// Platform [dart:io] UDP socket implementation.
class IoGcDatagramSocket implements GcDatagramSocket {
  IoGcDatagramSocket._(this._socket) {
    _subscription = _socket.listen((event) {
      if (event == RawSocketEvent.read) {
        final datagram = _socket.receive();
        if (datagram != null && !_datagrams.isClosed) {
          _datagrams.add(datagram);
        }
      }
    });
  }

  final RawDatagramSocket _socket;
  final StreamController<Datagram> _datagrams =
      StreamController<Datagram>.broadcast();
  StreamSubscription<RawSocketEvent>? _subscription;
  var _closed = false;

  @override
  bool get isBound => !_closed;

  @override
  int get port => _socket.port;

  @override
  Stream<Datagram> get datagrams => _datagrams.stream;

  /// Binds [port] and joins [multicastGroup] on [networkInterface].
  static Future<IoGcDatagramSocket> bindMulticast({
    required InternetAddress multicastGroup,
    required int port,
    NetworkInterface? networkInterface,
  }) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, port);
    socket.broadcastEnabled = true;
    socket.joinMulticast(multicastGroup, networkInterface);
    return IoGcDatagramSocket._(socket);
  }

  @override
  Future<void> bind(
    InternetAddress address,
    int port, {
    bool reuseAddress = true,
    bool reusePort = false,
  }) async {
    throw UnsupportedError(
      'Use IoGcDatagramSocket.bindMulticast or create a new socket',
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    _closed = true;
    _socket.close();
    if (!_datagrams.isClosed) {
      await _datagrams.close();
    }
  }
}

/// Creates a platform UDP datagram socket (unbound; call [GcDatagramSocket.bind]).
GcDatagramSocket createDatagramSocket() => _MutableDatagramSocket();

class _MutableDatagramSocket implements GcDatagramSocket {
  RawDatagramSocket? _socket;
  final StreamController<Datagram> _datagrams =
      StreamController<Datagram>.broadcast();
  StreamSubscription<RawSocketEvent>? _subscription;

  @override
  bool get isBound => _socket != null;

  @override
  int get port => _socket?.port ?? 0;

  @override
  Stream<Datagram> get datagrams => _datagrams.stream;

  @override
  Future<void> bind(
    InternetAddress address,
    int port, {
    bool reuseAddress = true,
    bool reusePort = false,
  }) async {
    if (_socket != null) {
      throw StateError('Datagram socket already bound');
    }
    _socket = await RawDatagramSocket.bind(
      address,
      port,
      reuseAddress: reuseAddress,
      reusePort: reusePort,
    );
    _subscription = _socket!.listen((event) {
      if (event == RawSocketEvent.read) {
        final datagram = _socket!.receive();
        if (datagram != null && !_datagrams.isClosed) {
          _datagrams.add(datagram);
        }
      }
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    _socket?.close();
    _socket = null;
    if (!_datagrams.isClosed) {
      await _datagrams.close();
    }
  }
}
