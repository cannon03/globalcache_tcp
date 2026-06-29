import 'dart:async';

import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/hdmi/cec.dart';
import 'package:globalcache_tcp/src/hdmi/matrix_active.dart';
import 'package:globalcache_tcp/src/hdmi/matrix_state.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// HDMI Matrix/Switch class API commands (§4.4.5).
class HdmiApi {
  HdmiApi(this._dispatcher);

  final RequestDispatcher _dispatcher;

  /// Polls matrix routing state via `getstate`.
  ///
  /// The response [MatrixPortState.linkedOutputPort] is the output port linked
  /// to [input], or `0` if the input is disabled.
  ///
  /// When [notify] is true, enables TCP change notification (Appendix C).
  Future<MatrixPortState> getMatrixState(
    ModulePort input, {
    bool notify = false,
  }) async {
    final params = notify ? ['notify'] : const <String>[];
    final response = await _dispatcher.send(
      GcCommand('getstate', address: input, params: params),
    );
    if (notify) {
      _dispatcher.registerNotifySubscription(
        ModulePortKey(input.module, input.port),
      );
    }
    final parsed = GcResponseLine.parse(response);
    if (parsed.name != 'state' || parsed.params.isEmpty) {
      throw FormatException('Expected state response, got: $response');
    }
    return MatrixPortState(
      inputPort: input.port,
      linkedOutputPort: int.parse(parsed.params.first),
    );
  }

  /// Sets matrix routing via `setstate`.
  ///
  /// [outputPort] `0` disables the input; `1`..`N` links it to that output.
  /// Selecting one input/output disables the previous selection (§4.4.5).
  Future<MatrixPortState> setMatrixState(
    ModulePort input,
    int outputPort,
  ) async {
    final response = await _dispatcher.send(
      GcCommand('setstate', address: input, params: [outputPort]),
    );
    final parsed = GcResponseLine.parse(response);
    if (parsed.name != 'state' || parsed.params.isEmpty) {
      throw FormatException('Expected state response, got: $response');
    }
    return MatrixPortState(
      inputPort: input.port,
      linkedOutputPort: int.parse(parsed.params.first),
    );
  }

  /// Polls active HDMI device detection via `getactive`.
  Future<MatrixActiveState> getActive(int module) async {
    final lines = await _dispatcher.sendMulti(
      GcCommand('getactive', params: [module]),
      isDone: (line) => line.trim().startsWith('endactive'),
    );
    return parseMatrixActiveResponse(lines);
  }

  /// Transmits a CEC message via `CEC` TX mode.
  Future<CecAck> cecTransmit(ModulePort output, CecMessage message) async {
    final response = await _dispatcher.send(
      GcCommand(
        'CEC',
        address: output,
        params: ['TX', message.wireFormat],
      ),
    );
    return _parseCecTxResponse(response);
  }

  /// Enables CEC RX mode and returns a stream of received messages.
  ///
  /// RX mode remains active for the life of the TCP connection (§4.4.5).
  /// Pass [enable] `false` to disable monitoring.
  Stream<CecRxMessage> cecReceive(
    ModulePort output, {
    bool enable = true,
  }) {
    final controller = StreamController<CecRxMessage>();
    late void Function(String) handler;

    handler = (String line) {
      final msg = CecRxMessage.tryParse(line);
      if (msg != null &&
          msg.outputPort.module == output.module &&
          msg.outputPort.port == output.port) {
        controller.add(msg);
      }
    };

    unawaited(_enableCecRx(output, enable).then((_) {
      _dispatcher.addUnsolicitedListener(handler);
      controller.onCancel = () {
        _dispatcher.removeUnsolicitedListener(handler);
      };
    }).catchError((Object error, StackTrace stackTrace) {
      controller.addError(error, stackTrace);
    }));

    return controller.stream;
  }

  Future<void> _enableCecRx(ModulePort output, bool enable) async {
    final mode = enable ? 'enabled' : 'disabled';
    await _dispatcher.send(
      GcCommand('CEC', address: output, params: ['RX', mode]),
    );
  }

  CecAck _parseCecTxResponse(String line) {
    final parts = line.split(',');
    if (parts.length < 4 || parts[0] != 'CEC' || parts[2] != 'TX') {
      throw FormatException('Expected CEC TX response, got: $line');
    }
    if (parts.length <= 4 || parts[4].isEmpty) {
      return CecAck.none;
    }
    return CecAck.parseOptional(parts[4]) ?? CecAck.none;
  }
}
