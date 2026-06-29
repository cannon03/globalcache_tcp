import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';
import 'package:globalcache_tcp/src/relay/relay_state.dart';
import 'package:globalcache_tcp/src/relay/relay_type.dart';

/// Relay class API commands (§4.4.3, Appendix D).
class RelayApi {
  RelayApi(this._dispatcher);

  final RequestDispatcher _dispatcher;

  /// Reads the configurable logical relay type via `get_RELAY`.
  Future<RelayType> getRelayType(ModulePort address) async {
    final response = await _dispatcher.send(
      GcCommand('get_RELAY', address: address),
    );
    return _parseRelayResponse(response);
  }

  /// Sets the configurable logical relay type via `set_RELAY`.
  ///
  /// [type] must be writable ([RelayType.isWritable]); [RelayType.unavailable]
  /// is response-only and will throw [ArgumentError].
  Future<RelayType> setRelayType(ModulePort address, RelayType type) async {
    if (!type.isWritable) {
      throw ArgumentError.value(type, 'type', 'cannot be set via set_RELAY');
    }
    final response = await _dispatcher.send(
      GcCommand('set_RELAY', address: address, params: [type.wireName]),
    );
    return _parseRelayResponse(response);
  }

  /// Reconfigures a logical relay following the Appendix D protocol.
  ///
  /// 1. Sets the relay to [RelayType.disabled].
  /// 2. Sets the relay to [newType].
  ///
  /// Returns the confirmed type after reconfiguration.
  Future<RelayType> reconfigureRelay(
    ModulePort address,
    RelayType newType,
  ) async {
    if (!newType.isWritable || newType == RelayType.disabled) {
      throw ArgumentError.value(
        newType,
        'newType',
        'must be a writable relay type (SPST, SPDT, or DPDT)',
      );
    }
    await setRelayType(address, RelayType.disabled);
    return setRelayType(address, newType);
  }

  /// Polls relay state via `getstate`.
  ///
  /// When [notify] is true, enables TCP change notification for this port
  /// (Appendix C) for the life of the connection.
  Future<RelayState> getState(ModulePort address, {bool notify = false}) async {
    final params = notify ? ['notify'] : const <String>[];
    final response = await _dispatcher.send(
      GcCommand('getstate', address: address, params: params),
    );
    if (notify) {
      _dispatcher.registerNotifySubscription(
        ModulePortKey(address.module, address.port),
      );
    }
    return _parseStateResponse(response);
  }

  /// Sets relay state via `setstate`.
  ///
  /// [pulsePeriod], when provided, pulses the relay to [state] for that
  /// duration before reverting to the previous state (§4.4.3).
  Future<RelayState> setState(
    ModulePort address,
    RelayState state, {
    Duration? pulsePeriod,
  }) async {
    final pulse = RelayPulse(state: state, pulsePeriod: pulsePeriod);
    final params = <Object>[pulse.state.wireValue];
    final periodMs = pulse.wirePeriodMs;
    if (periodMs != null) {
      params.add(periodMs);
    }
    final response = await _dispatcher.send(
      GcCommand('setstate', address: address, params: params),
    );
    return _parseStateResponse(response);
  }

  RelayType _parseRelayResponse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'RELAY' || parsed.params.isEmpty) {
      throw FormatException('Expected RELAY response, got: $line');
    }
    return RelayType.parse(parsed.params.first);
  }

  RelayState _parseStateResponse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'state' || parsed.params.isEmpty) {
      throw FormatException('Expected state response, got: $line');
    }
    return RelayState.parse(parsed.params.first);
  }
}
