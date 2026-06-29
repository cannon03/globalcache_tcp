import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// Transparent serial-to-network bridge on port 4999 (§4.4.2, Appendix B).
///
/// This is **not** the line-oriented command API on port 4998. Data is passed
/// through without framing or interpretation.
class RawSerialBridge {
  RawSerialBridge({
    required this.host,
    this.port = 4999,
  });

  final String host;

  /// TCP port for the serial bridge (4999 default; iTach may use 5000).
  final int port;

  Socket? _socket;
  StreamSubscription<Uint8List>? _subscription;
  final StreamController<List<int>> _incoming =
      StreamController<List<int>>.broadcast();

  bool get isConnected => _socket != null;

  /// Incoming raw bytes from the serial port.
  Stream<List<int>> get stream => _incoming.stream;

  /// Opens a raw TCP connection to the serial bridge socket (§4.4.2).
  Future<void> connect() async {
    if (_socket != null) {
      throw StateError('RawSerialBridge already connected');
    }
    _socket = await Socket.connect(host, port);
    _subscription = _socket!.listen(
      (data) => _incoming.add(data),
      onError: _incoming.addError,
      onDone: () {
        if (!_incoming.isClosed) {
          unawaited(_incoming.close());
        }
      },
    );
  }

  /// Sends raw bytes to the serial device.
  ///
  /// Prefer [writeAtomic] when multiple clients may be connected (Appendix B).
  void write(List<int> bytes) {
    final socket = _socket;
    if (socket == null) {
      throw StateError('RawSerialBridge not connected');
    }
    socket.add(bytes);
  }

  /// Sends [bytes] in a single socket write to reduce interleaving risk (Appendix B).
  void writeAtomic(List<int> bytes) {
    final socket = _socket;
    if (socket == null) {
      throw StateError('RawSerialBridge not connected');
    }
    socket.add(Uint8List.fromList(bytes));
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }
}
