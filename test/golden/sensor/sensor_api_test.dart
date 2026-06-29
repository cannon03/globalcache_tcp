import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/sensor/sensor_api.dart';
import 'package:globalcache_tcp/src/sensor/sensor_state.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';
import '../../helpers.dart';

void main() {
  group('SensorApi golden transcripts — §4.4.4', () {
    late ScriptableFakeTransport transport;
    late SensorApi api;

    setUp(() async {
      transport = ScriptableFakeTransport();
      final connection = await openConnection(transport);
      api = SensorApi(openDispatcher(connection));
    });

    tearDown(() async {
      await transport.close();
    });

    test('GC-100-06 getstate sensor port 2', () async {
      transport.when('getstate,3:2', 'state,3:2,1');
      expect(
        await api.getSensorState(const ModulePort(3, 2)),
        SensorState.on,
      );
    });

    test('Flex getstate sensor port 3 on module 2', () async {
      transport.when('getstate,2:3', 'state,2:3,0');
      expect(
        await api.getSensorState(const ModulePort(2, 3)),
        SensorState.off,
      );
    });

    test('Flex disable all notification for sensor port 1', () async {
      transport.when(
        'set_SENSORNOTIFY,1:2,0,0',
        'SENSORNOTIFY,1:2,0,0',
      );
      final settings = await api.setSensorNotify(
        const ModulePort(1, 2),
        const SensorNotifySettings(notifyPort: 0, notifyIntervalSeconds: 0),
      );
      expect(settings.notifyPort, 0);
      expect(settings.isUdpEnabled, isFalse);
    });

    test('Flex enable change notification UDP port 12345', () async {
      transport.when(
        'set_SENSORNOTIFY,1:2,12345,0',
        'SENSORNOTIFY,1:2,12345,0',
      );
      final settings = await api.setSensorNotify(
        const ModulePort(1, 2),
        const SensorNotifySettings(
          notifyPort: 12345,
          notifyIntervalSeconds: 0,
        ),
      );
      expect(settings.notifyPort, 12345);
      expect(settings.isPeriodicEnabled, isFalse);
    });

    test('Global Connect periodic notification with default debounce',
        () async {
      transport.when(
        'set_SENSORNOTIFY,1:1,54321,10',
        'SENSORNOTIFY,1:1,54321,10,100ms',
      );
      final settings = await api.setSensorNotify(
        const ModulePort(1, 1),
        const SensorNotifySettings(
          notifyPort: 54321,
          notifyIntervalSeconds: 10,
        ),
      );
      expect(settings.notifyIntervalSeconds, 10);
      expect(settings.debounce, const Duration(milliseconds: 100));
    });

    test('Global Connect debounce 500us', () async {
      transport.when(
        'set_SENSORNOTIFY,1:1,12345,10,500us',
        'SENSORNOTIFY,1:1,12345,10,500us',
      );
      final settings = await api.setSensorNotify(
        const ModulePort(1, 1),
        const SensorNotifySettings(
          notifyPort: 12345,
          notifyIntervalSeconds: 10,
          debounce: Duration(microseconds: 500),
        ),
      );
      expect(settings.debounce, const Duration(microseconds: 500));
    });
  });
}
