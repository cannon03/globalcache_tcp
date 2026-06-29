import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';
import 'package:globalcache_tcp/src/sensor/duration_string_codec.dart';
import 'package:globalcache_tcp/src/sensor/sensor_state.dart';

/// UDP/TCP sensor-notify configuration (§4.4.4).
class SensorNotifySettings {
  const SensorNotifySettings({
    required this.notifyPort,
    required this.notifyIntervalSeconds,
    this.debounce,
  });

  /// Destination UDP port (`0` disables all notifications).
  final int notifyPort;

  /// Periodic notification interval in seconds (`0` disables periodic).
  final int notifyIntervalSeconds;

  /// Minimum valid state duration before a change notification fires.
  ///
  /// Device default is 100 ms when omitted on write.
  final Duration? debounce;

  /// Whether UDP change notification is enabled.
  bool get isUdpEnabled => notifyPort != 0;

  /// Whether periodic UDP notification is enabled.
  bool get isPeriodicEnabled => notifyIntervalSeconds != 0;
}

/// Sensor class API commands (§4.4.4, Appendix C).
class SensorApi {
  SensorApi(this._dispatcher);

  final RequestDispatcher _dispatcher;

  /// TCP change-notification stream (Appendix C).
  Stream<StateChange> get stateChanges => _dispatcher.stateChanges;

  /// Polls sensor state via `getstate`.
  ///
  /// When [notify] is true, enables TCP change notification for this port
  /// (Appendix C) for the life of the connection.
  Future<SensorState> getSensorState(
    ModulePort address, {
    bool notify = false,
  }) async {
    final params = notify ? ['notify'] : const <String>[];
    final response = await _dispatcher.send(
      GcCommand('getstate', address: address, params: params),
    );
    if (notify) {
      _dispatcher.registerNotifySubscription(
        ModulePortKey(address.module, address.port),
      );
    }
    return SensorState.parseResponse(response);
  }

  /// Reads sensor-notify settings via `get_SENSORNOTIFY`.
  Future<SensorNotifySettings> getSensorNotify(ModulePort address) async {
    final response = await _dispatcher.send(
      GcCommand('get_SENSORNOTIFY', address: address),
    );
    return _parseSensorNotifyResponse(response);
  }

  /// Configures sensor-notify settings via `set_SENSORNOTIFY`.
  Future<SensorNotifySettings> setSensorNotify(
    ModulePort address,
    SensorNotifySettings settings,
  ) async {
    final params = <Object>[
      settings.notifyPort,
      settings.notifyIntervalSeconds,
    ];
    final debounce = settings.debounce;
    if (debounce != null) {
      params.add(DurationStringCodec.format(debounce));
    }
    final response = await _dispatcher.send(
      GcCommand('set_SENSORNOTIFY', address: address, params: params),
    );
    return _parseSensorNotifyResponse(response);
  }

  SensorNotifySettings _parseSensorNotifyResponse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'SENSORNOTIFY' || parsed.params.length < 2) {
      throw FormatException('Expected SENSORNOTIFY response, got: $line');
    }
    return SensorNotifySettings(
      notifyPort: int.parse(parsed.params[0]),
      notifyIntervalSeconds: int.parse(parsed.params[1]),
      debounce: parsed.params.length > 2
          ? DurationStringCodec.parse(parsed.params[2])
          : DurationStringCodec.defaultDebounce,
    );
  }
}
