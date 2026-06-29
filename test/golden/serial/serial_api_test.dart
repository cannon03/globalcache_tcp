import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/serial/serial_api.dart';
import 'package:globalcache_tcp/src/serial/serial_config.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';
import '../../helpers.dart';

void main() {
  group('SerialApi golden transcripts — §4.4.2', () {
    late ScriptableFakeTransport transport;
    late SerialApi api;

    setUp(() async {
      transport = ScriptableFakeTransport();
      final connection = await openConnection(transport);
      api = SerialApi(openDispatcher(connection), family: ProductFamily.iTach);
    });

    tearDown(() async {
      await transport.close();
    });

    test('GC-100-06 / iTach IP2SL get_SERIAL', () async {
      transport.when(
        'get_SERIAL,1:1',
        'SERIAL,1:1,19200,FLOW_NONE,PARITY_NO',
      );
      final config = await api.getSerialConfig(const ModulePort(1, 1));
      expect(config.baudRate, SerialBaudRate.b19200);
      expect(config.flowControl, SerialFlowControl.none);
      expect(config.parity, SerialParity.none);
    });

    test('GC-100-06 / iTach IP2SL set_SERIAL', () async {
      transport.when(
        'set_SERIAL,1:1,38400,FLOW_HARDWARE,PARITY_EVEN',
        'SERIAL,1:1,38400,FLOW_HARDWARE,PARITY_EVEN',
      );
      final config = await api.setSerialConfig(
        SerialConfig(
          address: const ModulePort(1, 1),
          baudRate: SerialBaudRate.b38400,
          flowControl: SerialFlowControl.hardware,
          parity: SerialParity.even,
          raw: '',
        ),
      );
      expect(config.baudRate, SerialBaudRate.b38400);
      expect(config.flowControl, SerialFlowControl.hardware);
      expect(config.parity, SerialParity.even);
    });

    test('Global Connect Serial get/set with stop bits', () async {
      final gcTransport = ScriptableFakeTransport();
      final gcApi = SerialApi(
        openDispatcher(await openConnection(gcTransport)),
        family: ProductFamily.globalConnect,
      );

      gcTransport.when(
        'get_SERIAL,1:1',
        'SERIAL,1:1,115200,FLOW_NONE,PARITY_NO,STOPBITS_1',
      );
      final current = await gcApi.getSerialConfig(const ModulePort(1, 1));
      expect(current.baudRate, SerialBaudRate.b115200);
      expect(current.stopBits, SerialStopBits.one);

      gcTransport.when(
        'set_SERIAL,1:1,9600,FLOW_HARDWARE,PARITY_EVEN,STOPBITS_2',
        'SERIAL,1:1,9600,FLOW_HARDWARE,PARITY_EVEN,STOPBITS_2',
      );
      final updated = await gcApi.setSerialConfig(
        SerialConfig(
          address: const ModulePort(1, 1),
          baudRate: SerialBaudRate.b9600,
          flowControl: SerialFlowControl.hardware,
          parity: SerialParity.even,
          stopBits: SerialStopBits.two,
          raw: '',
        ),
      );
      expect(updated.stopBits, SerialStopBits.two);
      await gcTransport.close();
    });

    test('Flex serial with cable id', () async {
      final flexTransport = ScriptableFakeTransport();
      final flexApi = SerialApi(
        openDispatcher(await openConnection(flexTransport)),
        family: ProductFamily.flex,
      );

      flexTransport.when(
        'get_SERIAL,1:1',
        'SERIAL,1:1,19200,FLOW_NONE,PARITY_NO,STOPBITS_1,CABLE_3',
      );
      final current = await flexApi.getSerialConfig(const ModulePort(1, 1));
      expect(current.cableId, SerialCableId.rs232);

      flexTransport.when(
        'set_SERIAL,1:1,9600,FLOW_HARDWARE,PARITY_EVEN,STOPBITS_2,CABLE_4',
        'SERIAL,1:1,9600,FLOW_HARDWARE,PARITY_EVEN,STOPBITS_2,CABLE_4',
      );
      final updated = await flexApi.setSerialConfig(
        SerialConfig(
          address: const ModulePort(1, 1),
          baudRate: SerialBaudRate.b9600,
          flowControl: SerialFlowControl.hardware,
          parity: SerialParity.even,
          stopBits: SerialStopBits.two,
          cableId: SerialCableId.rs485,
          raw: '',
        ),
      );
      expect(updated.cableId, SerialCableId.rs485);
      expect(updated.duplex, isNull);
      await flexTransport.close();
    });
  });
}
