import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'gc_transport.dart';
import 'line_codec.dart';

/// Real [dart:io] socket transport for Global Caché command API (§4.1).
class TcpTransport implements GcTransport {
  TcpTransport({LineCodec? codec}) : _codec = codec ?? const LineCodec();

  final LineCodec _codec;
  Socket? _socket;
  final StreamController<String> _lines =
      StreamController<String>.broadcast(sync: true);
  StreamSubscription<Uint8List>? _subscription;
  var _buffer = '';

  @override
  bool get isConnected => _socket != null;

  @override
  Stream<String> get lines => _lines.stream;

  @override
  Future<void> connect(String host, {int port = 4998}) async {
    if (_socket != null) {
      throw StateError('Transport already connected');
    }
    _socket = await Socket.connect(host, port);
    _subscription = _socket!.listen(
      (data) {
        _buffer += String.fromCharCodes(data);
        final (complete, remainder) = _codec.splitBuffer(_buffer);
        _buffer = remainder;
        for (final line in complete) {
          _lines.add(line);
        }
      },
      onError: _lines.addError,
      onDone: () {
        if (!_lines.isClosed) {
          unawaited(_lines.close());
        }
      },
    );
  }

  @override
  void writeLine(String line) {
    final socket = _socket;
    if (socket == null) {
      throw StateError('Transport not connected');
    }
    socket.write(_codec.encode(line));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
    if (!_lines.isClosed) {
      await _lines.close();
    }
    _buffer = '';
  }
}
