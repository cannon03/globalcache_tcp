import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/notify/change_notification.dart';
import 'package:globalcache_tcp/src/sensor/sensor_state.dart';
import 'package:test/test.dart';

import '../../fakes/fake_tcp_transport.dart';
import '../../helpers.dart';

void main() {
  group('Change notification', () {
    late FakeTcpTransport transport;
    late RequestDispatcher dispatcher;

    setUp(() async {
      transport = FakeTcpTransport();
      final connection = await openConnection(transport);
      dispatcher = openDispatcher(connection);
    });

    tearDown(() async {
      dispatcher.dispose();
      await transport.close();
    });

    test('isChangeNotificationLine detects state and statechange', () {
      expect(isChangeNotificationLine('state,1:1,0'), isTrue);
      expect(isChangeNotificationLine('statechange,3:2,1'), isTrue);
      expect(isChangeNotificationLine('version,0,3.2-12'), isFalse);
      expect(isChangeNotificationLine('completeir,1:1,123'), isFalse);
    });

    test('StateChange.tryParse extracts module, port, state', () {
      final change = StateChange.tryParse('statechange,3:2,1');
      expect(change, isNotNull);
      expect(change!.module, 3);
      expect(change.port, 2);
      expect(change.state, '1');
      expect(change.raw, 'statechange,3:2,1');
    });

    test('StateChange.tryParse accepts state response format', () {
      final change = StateChange.tryParse('state,1:1,0');
      expect(change?.state, '0');
    });

    test('StateChange.tryParse returns null for invalid lines', () {
      expect(StateChange.tryParse('IR,1:1,SENSOR'), isNull);
      expect(StateChange.tryParse('state,1:1'), isNull);
    });

    test('dispatcher stateChanges stream receives notifications', () async {
      final changes = <StateChange>[];
      final sub = dispatcher.stateChanges.listen(changes.add);

      transport.simulateIncoming('statechange,3:2,1');
      transport.simulateIncoming('state,1:1,0');
      await Future<void>.delayed(Duration.zero);

      expect(changes, hasLength(2));
      expect(changes[0].module, 3);
      expect(changes[1].port, 1);

      await sub.cancel();
    });

    test('SensorState integrates with StateChange', () {
      final change = StateChange.tryParse('statechange,2:3,0')!;
      expect(SensorState.fromStateChange(change), SensorState.off);
      expect(SensorState.tryParseLine('state,2:3,1'), SensorState.on);
    });

    test('ModulePortKey string format', () {
      expect(const ModulePortKey(1, 2).toString(), '1:2');
    });
  });
}
