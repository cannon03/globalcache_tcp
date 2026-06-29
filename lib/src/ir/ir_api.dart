import 'dart:async';

import 'package:globalcache_tcp/src/connection/gc_connection.dart';
import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/ir/ir_code.dart';
import 'package:globalcache_tcp/src/ir/ir_port_mode.dart';
import 'package:globalcache_tcp/src/protocol/capabilities.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Infrared class API commands (§4.4.1, Appendix A).
class IrApi {
  IrApi(
    this._dispatcher,
    this._connection, {
    this.family,
  });

  final RequestDispatcher _dispatcher;
  final GcConnection _connection;
  final ProductFamily? family;

  ModulePort _effectiveAddress(ModulePort address) => ModulePort(
        address.module,
        GcCapabilities.effectivePort(
            family ?? ProductFamily.unknown, address.port),
      );

  /// Reads IR port mode via [get_IR] (§4.4.1).
  Future<IrPortMode> getIrMode(ModulePort address) async {
    final effective = _effectiveAddress(address);
    final response = await _dispatcher.send(
      GcCommand('get_IR', address: effective),
    );
    final parsed = GcResponseLine.parse(response);
    if (parsed.name != 'IR' || parsed.params.isEmpty) {
      throw FormatException('Invalid IR response: $response');
    }
    return IrPortMode.parse(parsed.params.first);
  }

  /// Sets IR port mode via [set_IR] (§4.4.1).
  Future<IrPortMode> setIrMode(ModulePort address, IrPortMode mode) async {
    final effective = _effectiveAddress(address);
    final response = await _dispatcher.send(
      GcCommand('set_IR', address: effective, params: [mode.wireValue]),
    );
    final parsed = GcResponseLine.parse(response);
    if (parsed.name != 'IR' || parsed.params.isEmpty) {
      throw FormatException('Invalid IR response: $response');
    }
    return IrPortMode.parse(parsed.params.first);
  }

  /// Transmits an IR code via [sendir] (§4.4.1).
  ///
  /// Returns the echoed code [GcIrCode.id] on `completeir`, or throws if the
  /// port responds with `busyir`.
  Future<int> sendIr(ModulePort address, GcIrCode code) async {
    code.validate();
    final effective = _effectiveAddress(address);
    final response = await _dispatcher.send(
      code.toSendIrCommand(effective),
    );
    final parsed = GcResponseLine.parse(response);
    if (parsed.name == 'busyir') {
      throw StateError('IR port busy: $effective');
    }
    if (parsed.name != 'completeir') {
      throw FormatException('Unexpected sendir response: $response');
    }
    if (parsed.params.isNotEmpty) {
      return int.parse(parsed.params.first);
    }
    return code.id;
  }

  /// Stops active IR transmission via [stopir] (§4.4.1).
  Future<void> stopIr(ModulePort address) async {
    final effective = _effectiveAddress(address);
    await _dispatcher.send(GcCommand('stopir', address: effective));
  }

  /// IR Learner session via [get_IRL] / [stop_IRL] (§4.4.1).
  IrLearner learner() => IrLearner(_dispatcher, _connection);

  /// IR receive session via [receiveIR] (§4.4.1).
  IrReceiver receiver(ModulePort address) =>
      IrReceiver(_dispatcher, _connection, _effectiveAddress(address));
}

/// Streams IR codes learned from the on-device IR learner (§4.4.1).
class IrLearner {
  IrLearner(this._dispatcher, this._connection);

  final RequestDispatcher _dispatcher;
  final GcConnection _connection;

  StreamController<GcIrCode>? _controller;
  void Function(String line)? _handler;
  var _active = false;

  /// Enables the IR learner and streams learned codes as [GcIrCode].
  ///
  /// Remains active until [stop] or the connection closes.
  Stream<GcIrCode> start() {
    if (_active) {
      throw StateError('IR learner already active');
    }
    _active = true;
    _controller = StreamController<GcIrCode>.broadcast(
      onCancel: () => unawaited(stop()),
    );

    _handler = (line) {
      final trimmed = line.trim();
      if (trimmed.startsWith('sendir,')) {
        try {
          _controller?.add(GcIrCode.parse(trimmed));
        } on FormatException {
          // Ignore malformed learner lines.
        }
      }
    };
    _connection.addUnsolicitedHandler(_handler!);

    unawaited(_startAsync());
    return _controller!.stream;
  }

  Future<void> _startAsync() async {
    try {
      final response = await _dispatcher.send(const GcCommand('get_IRL'));
      if (!response.contains('IR Learner Enabled')) {
        throw StateError('Unexpected IRL response: $response');
      }
    } catch (e, st) {
      _controller?.addError(e, st);
      await stop();
    }
  }

  /// Disables the IR learner via [stop_IRL] (§4.4.1).
  Future<void> stop() async {
    if (!_active) return;
    _active = false;
    if (_handler != null) {
      _connection.removeUnsolicitedHandler(_handler!);
      _handler = null;
    }
    try {
      await _dispatcher.send(const GcCommand('stop_IRL'));
    } finally {
      await _controller?.close();
      _controller = null;
    }
  }
}

/// Streams IR codes received on a configured receiver port (§4.4.1).
class IrReceiver {
  IrReceiver(this._dispatcher, this._connection, this.address);

  final RequestDispatcher _dispatcher;
  final GcConnection _connection;
  final ModulePort address;

  StreamController<GcIrCode>? _controller;
  void Function(String line)? _handler;
  var _active = false;

  /// Enables IR receive mode and streams incoming codes.
  Stream<GcIrCode> enable() {
    if (_active) {
      throw StateError('IR receiver already enabled on $address');
    }
    _active = true;
    _controller = StreamController<GcIrCode>.broadcast(
      onCancel: () => unawaited(disable()),
    );

    _handler = (line) {
      final trimmed = line.trim();
      if (trimmed.startsWith('sendir,')) {
        try {
          _controller?.add(GcIrCode.parse(trimmed));
        } on FormatException {
          // Ignore malformed receive lines.
        }
      }
    };
    _connection.addUnsolicitedHandler(_handler!);

    unawaited(_enableAsync());
    return _controller!.stream;
  }

  Future<void> _enableAsync() async {
    try {
      await _dispatcher.send(
        GcCommand('receiveIR', address: address, params: ['enabled']),
      );
    } catch (e, st) {
      _controller?.addError(e, st);
      await disable();
    }
  }

  /// Disables IR receive mode (§4.4.1).
  Future<void> disable() async {
    if (!_active) return;
    _active = false;
    if (_handler != null) {
      _connection.removeUnsolicitedHandler(_handler!);
      _handler = null;
    }
    try {
      await _dispatcher.send(
        GcCommand('receiveIR', address: address, params: ['disabled']),
      );
    } finally {
      await _controller?.close();
      _controller = null;
    }
  }
}

/// Smooth Continuous IR Repeat helper (Appendix A).
///
/// Periodically re-sends the same [sendir] request while active so the device
/// resets its repeat counter (iTach/Flex).
class IrRepeater {
  IrRepeater(this._api, this.address, this.code, {this.interval});

  final IrApi _api;
  final ModulePort address;
  final GcIrCode code;

  /// Interval between repeat [sendIr] calls.
  final Duration? interval;

  Timer? _timer;
  var _active = false;

  /// Starts periodic retransmission.
  Future<void> start() async {
    if (_active) return;
    _active = true;
    await _api.sendIr(address, code);
    final period = interval ?? _defaultInterval(code);
    _timer = Timer.periodic(period, (_) {
      if (_active) {
        unawaited(_api.sendIr(address, code));
      }
    });
  }

  /// Stops retransmission and sends [stopir].
  Future<void> stop() async {
    _active = false;
    _timer?.cancel();
    _timer = null;
    await _api.stopIr(address);
  }

  static Duration _defaultInterval(GcIrCode code) {
    // Heuristic: half the estimated single-transmission time.
    final pairCount = code.pulsePairs.length;
    final estimatedUs = pairCount * 1000;
    final ms = (estimatedUs / 1000).clamp(50, 500).round();
    return Duration(milliseconds: ms);
  }
}
