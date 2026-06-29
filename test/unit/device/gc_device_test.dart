import 'package:globalcache_tcp/src/connection/connection_mode.dart';
import 'package:globalcache_tcp/src/device/gc_device.dart';
import 'package:globalcache_tcp/src/ir/ir_code.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/relay/relay_state.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';

void main() {
  group('GcDevice end-to-end', () {
    late ScriptableFakeTransport transport;

    setUp(() {
      transport = ScriptableFakeTransport();
      _wireGlobalConnectDevice(transport);
    });

    tearDown(() async {
      await transport.close();
    });

    test('connect resolves modules from getdevices', () async {
      final device = await GcDevice.connect(
        '192.168.0.100',
        transport: transport,
        family: ProductFamily.globalConnect,
      );

      expect(device.modules, hasLength(2));
      expect(device.modules[0].isModule, isTrue);
      expect(device.modules[1].isRelay, isTrue);
      expect(device.modules[1].portCount, 6);

      await device.dispose();
    });

    test('common.getVersion over session', () async {
      final device = await GcDevice.connect(
        '192.168.0.100',
        transport: transport,
        family: ProductFamily.globalConnect,
      );

      final version = await device.common.getVersion();
      expect(version.version, '710-4003-01');

      await device.dispose();
    });

    test('relay API accessible when relay module present', () async {
      transport.when('getstate,1:1,notify', 'state,1:1,0');
      transport.when('setstate,1:1,1', 'state,1:1,1');

      final device = await GcDevice.connect(
        '192.168.0.100',
        transport: transport,
        family: ProductFamily.globalConnect,
      );

      expect(await device.relay.getState(const ModulePort(1, 1), notify: true),
          RelayState.off);
      expect(
          await device.relay.setState(const ModulePort(1, 1), RelayState.on1),
          RelayState.on1);

      await device.dispose();
    });

    test('ir API throws when no IR module', () async {
      final device = await GcDevice.connect(
        '192.168.0.100',
        transport: transport,
        family: ProductFamily.globalConnect,
      );

      expect(() => device.ir, throwsUnsupportedError);

      await device.dispose();
    });

    test('full session: version, devices, relay state', () async {
      transport.when('setstate,1:2,0', 'state,1:2,0');

      final device = await GcDevice.connect(
        '192.168.0.100',
        transport: transport,
        family: ProductFamily.globalConnect,
        mode: ConnectionMode.persistent,
      );

      final version = await device.common.getVersion();
      final modules = await device.resolveCapabilities();
      final state = await device.relay.setState(
        const ModulePort(1, 2),
        RelayState.off,
      );

      expect(version.version, isNotEmpty);
      expect(modules.any((m) => m.isRelay), isTrue);
      expect(state, RelayState.off);
      expect(transport.written.first, 'getdevices');
      expect(transport.isConnected, isTrue);

      await device.close();
      expect(transport.isConnected, isFalse);
    });
  });

  group('GcDevice with IR module', () {
    test('sendIr completes on completeir response', () async {
      final transport = ScriptableFakeTransport();
      transport.when('getdevices', [
        'device,0,0 MODULE',
        'device,1,3 IR',
        'endlistdevices',
      ]);
      transport.when('getversion', '710-4001-01');
      transport.whenMatches(
        RegExp(r'^sendir,1:1,'),
        (_) => 'completeir,1:1,42',
      );

      final device = await GcDevice.connect(
        '192.168.1.50',
        transport: transport,
        family: ProductFamily.globalConnect,
      );

      final code = GcIrCode(
        id: 42,
        frequencyHz: 40000,
        repeat: 1,
        offset: 1,
        pulsePairs: const [IrPulsePair(96, 24)],
      );

      expect(await device.ir.sendIr(const ModulePort(1, 1), code), 42);
      await device.dispose();
    });
  });
}

void _wireGlobalConnectDevice(ScriptableFakeTransport transport) {
  transport.when('getdevices', [
    'device,0,0 MODULE',
    'device,1,6 RELAY_SPST_3A',
    'endlistdevices',
  ]);
  transport.when('getversion', '710-4003-01');
}
