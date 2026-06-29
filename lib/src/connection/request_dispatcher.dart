import 'dart:async';

import 'package:globalcache_tcp/src/connection/gc_connection.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/errors/gc_exception.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Correlates requests with responses and routes unsolicited lines.
class RequestDispatcher {
  RequestDispatcher(this._connection, {this.family});

  final GcConnection _connection;
  ProductFamily? family;

  final _notifyController = StreamController<StateChange>.broadcast();
  final Set<String> _notifySubscriptions = {};
  final List<void Function(String line)> _lineListeners = [];

  /// Stream of state change notifications (Appendix C).
  Stream<StateChange> get stateChanges => _notifyController.stream;

  void start() {
    _connection.addUnsolicitedHandler(_handleLine);
  }

  void _handleLine(String line) {
    for (final listener in List.of(_lineListeners)) {
      listener(line);
    }

    final parsed = GcResponseLine.parse(line, family: family);
    if (parsed.name == 'statechange' || parsed.name == 'state') {
      final change = StateChange.tryParse(line);
      if (change != null) {
        _notifyController.add(change);
      }
    }
  }

  /// Registers a listener for unsolicited lines (CEC RX, etc.).
  void addUnsolicitedListener(void Function(String line) listener) {
    _lineListeners.add(listener);
  }

  /// Removes a previously registered unsolicited line listener.
  void removeUnsolicitedListener(void Function(String line) listener) {
    _lineListeners.remove(listener);
  }

  Future<String> send(GcCommand command, {Duration? timeout}) async {
    final line = command.serialize();
    final response = await _connection.sendLine(line, timeout: timeout);
    _throwIfError(response);
    return response;
  }

  Future<List<String>> sendMulti(
    GcCommand command, {
    required bool Function(String line) isDone,
    Duration? timeout,
  }) async {
    final responses = await _connection.sendLineMulti(
      command.serialize(),
      isDone: (line) {
        _throwIfError(line);
        return isDone(line);
      },
      timeout: timeout,
    );
    return responses;
  }

  Future<String> sendNoResponse(GcCommand command) async {
    await _connection.sendLine(
      command.serialize(),
      expectResponse: false,
    );
    return '';
  }

  void registerNotifySubscription(ModulePortKey key) {
    _notifySubscriptions.add(key.toString());
  }

  void dispose() {
    _connection.removeUnsolicitedHandler(_handleLine);
    _notifySubscriptions.clear();
    _lineListeners.clear();
    if (!_notifyController.isClosed) {
      unawaited(_notifyController.close());
    }
  }

  void _throwIfError(String line) {
    final parsed = GcResponseLine.parse(line, family: family);
    if (parsed.isError) {
      throw GcException.parse(line, family: family);
    }
  }
}

/// Parsed `state` / `statechange` notification (Appendix C).
class StateChange {
  const StateChange({
    required this.module,
    required this.port,
    required this.state,
    required this.raw,
  });

  final int module;
  final int port;
  final String state;
  final String raw;

  static StateChange? tryParse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'state' && parsed.name != 'statechange') {
      return null;
    }
    if (parsed.address == null || parsed.params.isEmpty) return null;
    return StateChange(
      module: parsed.address!.module,
      port: parsed.address!.port,
      state: parsed.params.first,
      raw: line,
    );
  }
}

class ModulePortKey {
  const ModulePortKey(this.module, this.port);
  final int module;
  final int port;

  @override
  String toString() => '$module:$port';
}
