import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/relay/relay_api.dart';
import 'package:globalcache_tcp/src/relay/relay_state.dart';
import 'package:globalcache_tcp/src/relay/relay_type.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';
import '../../helpers.dart';

void main() {
  group('RelayApi golden transcripts — §4.4.3 & Appendix D', () {
    late ScriptableFakeTransport transport;
    late RelayApi api;
    const address = ModulePort(1, 1);

    setUp(() async {
      transport = ScriptableFakeTransport();
      final connection = await openConnection(transport);
      api = RelayApi(openDispatcher(connection));
    });

    tearDown(() async {
      await transport.close();
    });

    test('Flex FLC-RS configure logical relay 1 as SPST', () async {
      transport.when('get_RELAY,1:1', 'RELAY,1:1,Disabled');
      transport.when('set_RELAY,1:1,SPST', 'RELAY,1:1,SPST');

      expect(await api.getRelayType(address), RelayType.disabled);
      expect(await api.setRelayType(address, RelayType.spst), RelayType.spst);
    });

    test('Flex FLC-RS configure logical relay 1 as SPDT', () async {
      transport.when('set_RELAY,1:1,Disabled', 'RELAY,1:1,Disabled');
      transport.when('set_RELAY,1:2,Disabled', 'RELAY,1:2,Disabled');
      transport.when('set_RELAY,1:1,SPDT', 'RELAY,1:1,SPDT');

      await api.setRelayType(const ModulePort(1, 1), RelayType.disabled);
      await api.setRelayType(const ModulePort(1, 2), RelayType.disabled);
      expect(
        await api.setRelayType(const ModulePort(1, 1), RelayType.spdt),
        RelayType.spdt,
      );
    });

    test('Appendix D SPST to DPDT reconfiguration on port 3', () async {
      const port3 = ModulePort(1, 3);
      transport.when('get_RELAY,1:3', 'RELAY,1:3,SPST');
      transport.when('set_RELAY,1:3,Disabled', 'RELAY,1:3,Disabled');
      transport.when('set_RELAY,1:3,DPDT', 'RELAY,1:3,DPDT');

      expect(await api.getRelayType(port3), RelayType.spst);
      expect(
        await api.reconfigureRelay(port3, RelayType.dpdt),
        RelayType.dpdt,
      );
      expect(transport.written, [
        'get_RELAY,1:3',
        'set_RELAY,1:3,Disabled',
        'set_RELAY,1:3,DPDT',
      ]);
    });

    test('GC-100-12 setstate relay off', () async {
      const relayPort = ModulePort(3, 2);
      transport.when('setstate,3:2,0', 'state,3:2,0');
      expect(
        await api.setState(relayPort, RelayState.off),
        RelayState.off,
      );
    });

    test('Global Connect getstate with notify', () async {
      const relayPort = ModulePort(1, 1);
      transport.when('getstate,1:1,notify', 'state,1:1,0');
      expect(
        await api.getState(relayPort, notify: true),
        RelayState.off,
      );
    });

    test('Flex setstate SPST on and SPDT on2', () async {
      transport.when('setstate,1:3,1', 'state,1:3,1');
      transport.when('setstate,1:1,2', 'state,1:1,2');

      expect(await api.setState(const ModulePort(1, 3), RelayState.on1),
          RelayState.on1);
      expect(await api.setState(const ModulePort(1, 1), RelayState.on2),
          RelayState.on2);
    });

    test('Flex pulse relay 500ms', () async {
      transport.when('setstate,1:1,1,500', 'state,1:1,1');
      expect(
        await api.setState(
          const ModulePort(1, 1),
          RelayState.on1,
          pulsePeriod: const Duration(milliseconds: 500),
        ),
        RelayState.on1,
      );
    });
  });
}
