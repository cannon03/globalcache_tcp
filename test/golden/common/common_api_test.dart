import 'package:globalcache_tcp/src/common/blink.dart';
import 'package:globalcache_tcp/src/common/common_api.dart';
import 'package:globalcache_tcp/src/common/devices.dart';
import 'package:globalcache_tcp/src/common/net_config.dart';
import 'package:globalcache_tcp/src/common/version.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';
import '../../helpers.dart';

void main() {
  group('CommonApi golden transcripts — §4.3', () {
    late ScriptableFakeTransport transport;
    late CommonApi api;

    setUp(() async {
      transport = ScriptableFakeTransport();
      final connection = await openConnection(transport);
      api = CommonApi(openDispatcher(connection), family: ProductFamily.gc100);
    });

    tearDown(() async {
      await transport.close();
    });

    test('getversion GC-100-12', () async {
      transport.when('getversion', 'version,0,3.2-12');
      final version = await api.getVersion();
      expect(version.version, '3.2-12');
      expect(version.module, 0);
      expect(transport.written, ['getversion']);
    });

    test('getversion Flex WiFi', () async {
      final flexTransport = ScriptableFakeTransport()
        ..when('getversion', '710-2000-20');
      final flexConnection = await openConnection(flexTransport);
      final flexApi = CommonApi(
        openDispatcher(flexConnection),
        family: ProductFamily.flex,
      );
      final version = await flexApi.getVersion();
      expect(version.version, '710-2000-20');
      expect(version.module, isNull);
      await flexTransport.close();
    });

    test('getdevices GC-100-12', () async {
      transport.when('getdevices', [
        'device,1,1 SERIAL',
        'device,2,1 SERIAL',
        'device,3,3 RELAY',
        'device,4,3 IR',
        'device,5,3 IR',
        'endlistdevices',
      ]);
      final devices = await api.getDevices();
      expect(devices, hasLength(5));
      expect(devices[0].module, 1);
      expect(devices[0].type, PortType.serial);
      expect(devices[3].type, PortType.ir);
      expect(transport.written, ['getdevices']);
    });

    test('getdevices iTach IP2IR', () async {
      transport.clearRules();
      transport.when('getdevices', [
        'device,0,0 ETHERNET',
        'device,1,3 IR',
        'endlistdevices',
      ]);
      final devices = await api.getDevices();
      expect(devices, hasLength(2));
      expect(devices[0].type, PortType.ethernet);
      expect(devices[1].portCount, 3);
    });

    test('getdevices Flex WiFi serial cable', () async {
      transport.clearRules();
      transport.when('getdevices', [
        'device,0,0 WIFI',
        'device,1,1 SERIAL',
        'endlistdevices',
      ]);
      final devices = await api.getDevices();
      expect(devices[0].type, PortType.wifi);
      expect(devices[1].type, PortType.serial);
    });

    test('getdevices Global Connect Relay 6-port', () async {
      transport.clearRules();
      transport.when('getdevices', [
        'device,0,0 MODULE',
        'device,1,6 RELAY_SPST_3A',
        'endlistdevices',
      ]);
      final devices = await api.getDevices();
      expect(devices[1].type, PortType.relay);
      expect(devices[1].subtype, 'SPST_3A');
      expect(devices[1].portCount, 6);
    });

    test('blink enable and disable — no response', () async {
      transport.when('blink,1', null);
      transport.when('blink,0', null);
      await api.blink(BlinkMode.enabled);
      await api.blink(BlinkMode.disabled);
      expect(transport.written, ['blink,1', 'blink,0']);
      expect(blinkCommand(BlinkMode.enabled).serialize(), 'blink,1');
    });

    test('get_NET Global Connect', () async {
      transport.clearRules();
      transport.when(
        'get_NET,0:1',
        'NET,0:1,UNLOCKED,DHCP,192.168.0.100,255.255.255.0,192.168.0.1',
      );
      final config = await api.getNetworkConfig(const ModulePort(0, 1));
      expect(config.configLock, ConfigLock.unlocked);
      expect(config.ipConfig, IpConfigMode.dhcp);
      expect(config.ipAddress, '192.168.0.100');
    });

    test('set_NET GC-100-12', () async {
      transport.clearRules();
      transport.when(
        'set_NET,0:1,UNLOCKED,STATIC,192.168.0.50,255.255.255.0,192.168.0.1',
        'NET,0:1,UNLOCKED,STATIC,192.168.0.50,255.255.255.0,192.168.0.1',
      );
      final config = await api.setNetworkConfig(
        NetworkConfig(
          address: const ModulePort(0, 1),
          configLock: ConfigLock.unlocked,
          ipConfig: IpConfigMode.static_,
          ipAddress: '192.168.0.50',
          subnet: '255.255.255.0',
          gateway: '192.168.0.1',
          raw: '',
        ),
      );
      expect(config.ipAddress, '192.168.0.50');
      expect(config.ipConfig, IpConfigMode.static_);
    });
  });

  group('GcVersion and device list parsers', () {
    test('parses iTach bare version line', () {
      final v = GcVersion.parse('710-1005-XX');
      expect(v.version, '710-1005-XX');
    });

    test('parseDeviceList stops at sentinel', () {
      final devices = parseDeviceList([
        'device,1,3 IR',
        'endlistdevices',
        'device,9,9 IR',
      ]);
      expect(devices, hasLength(1));
    });
  });
}
