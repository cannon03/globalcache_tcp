import 'dart:async';

import 'package:globalcache_tcp/src/connection/connection_mode.dart';
import 'package:globalcache_tcp/src/transport/gc_transport.dart';

/// Default command/response timeout.
const defaultGcTimeout = Duration(seconds: 5);

/// Manages a TCP session to a Global Caché device (§3).
class GcConnection {
  GcConnection({
    required GcTransport transport,
    this.host,
    this.port = 4998,
    this.mode = ConnectionMode.momentary,
    this.defaultTimeout = defaultGcTimeout,
  }) : _transport = transport;

  final GcTransport _transport;
  final String? host;
  final int port;
  final ConnectionMode mode;
  final Duration defaultTimeout;

  StreamSubscription<String>? _lineSubscription;
  final List<void Function(String line)> _unsolicitedHandlers = [];

  bool get isConnected => _transport.isConnected;

  /// Opens the transport if not already connected.
  Future<void> open({String? host, int? port}) async {
    if (_transport.isConnected) return;
    final targetHost = host ?? this.host;
    if (targetHost == null) {
      throw ArgumentError('host must be provided');
    }
    await _transport.connect(targetHost, port: port ?? this.port);
    _lineSubscription ??= _transport.lines.listen(_onLine);
  }

  void _onLine(String line) {
    for (final handler in List.of(_unsolicitedHandlers)) {
      handler(line);
    }
  }

  /// Registers a handler for unsolicited lines (notify, IRL, receiveIR, etc.).
  void addUnsolicitedHandler(void Function(String line) handler) {
    _unsolicitedHandlers.add(handler);
  }

  void removeUnsolicitedHandler(void Function(String line) handler) {
    _unsolicitedHandlers.remove(handler);
  }

  /// Sends [line] and waits for the next response line.
  Future<String> sendLine(
    String line, {
    Duration? timeout,
    bool expectResponse = true,
  }) async {
    if (!_transport.isConnected) {
      await open();
    }

    if (!expectResponse) {
      _transport.writeLine(line);
      if (mode == ConnectionMode.momentary) {
        await close();
      }
      return '';
    }

    final completer = Completer<String>();
    late StreamSubscription<String> sub;
    sub = _transport.lines.listen(
      (response) {
        if (!completer.isCompleted) {
          completer.complete(response);
          sub.cancel();
        }
      },
      onError: completer.completeError,
    );

    _transport.writeLine(line);

    try {
      final response = await completer.future.timeout(
        timeout ?? defaultTimeout,
        onTimeout: () => throw TimeoutException(
          'Timed out waiting for response to: $line',
          timeout ?? defaultTimeout,
        ),
      );
      if (mode == ConnectionMode.momentary) {
        await close();
      }
      return response;
    } finally {
      await sub.cancel();
    }
  }

  /// Sends multiple lines and collects responses until [isDone] returns true.
  Future<List<String>> sendLineMulti(
    String line, {
    required bool Function(String line) isDone,
    Duration? timeout,
  }) async {
    if (!_transport.isConnected) {
      await open();
    }

    final responses = <String>[];
    final completer = Completer<void>();
    late StreamSubscription<String> sub;
    sub = _transport.lines.listen(
      (response) {
        responses.add(response);
        if (isDone(response)) {
          if (!completer.isCompleted) completer.complete();
          sub.cancel();
        }
      },
      onError: completer.completeError,
    );

    _transport.writeLine(line);

    try {
      await completer.future.timeout(
        timeout ?? defaultTimeout,
        onTimeout: () => throw TimeoutException(
          'Timed out waiting for multi-line response to: $line',
          timeout ?? defaultTimeout,
        ),
      );
      if (mode == ConnectionMode.momentary) {
        await close();
      }
      return responses;
    } finally {
      await sub.cancel();
    }
  }

  Future<void> close() async {
    await _lineSubscription?.cancel();
    _lineSubscription = null;
    _unsolicitedHandlers.clear();
    await _transport.close();
  }
}
