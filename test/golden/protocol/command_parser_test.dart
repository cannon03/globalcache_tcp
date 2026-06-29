import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/errors/gc_exception.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';
import 'package:test/test.dart';

void main() {
  group('GcCommand serialize', () {
    test('command without address', () {
      expect(const GcCommand('getversion').serialize(), 'getversion');
      expect(const GcCommand('getdevices').serialize(), 'getdevices');
      expect(const GcCommand('get_IRL').serialize(), 'get_IRL');
    });

    test('command with module:port address', () {
      expect(
        GcCommand('get_IR', address: const ModulePort(1, 1)).serialize(),
        'get_IR,1:1',
      );
      expect(
        GcCommand('get_NET', address: const ModulePort(0, 1)).serialize(),
        'get_NET,0:1',
      );
    });

    test('command with parameters', () {
      expect(
        GcCommand(
          'set_IR',
          address: const ModulePort(4, 2),
          params: ['SENSOR'],
        ).serialize(),
        'set_IR,4:2,SENSOR',
      );
      expect(
        GcCommand('blink', params: [1]).serialize(),
        'blink,1',
      );
      expect(
        GcCommand(
          'setstate',
          address: const ModulePort(3, 2),
          params: [0],
        ).serialize(),
        'setstate,3:2,0',
      );
    });

    test('sendir with full pulse train (§4.4.1 example)', () {
      final command = GcCommand(
        'sendir',
        address: const ModulePort(1, 1),
        params: [
          123,
          40000,
          1,
          1,
          96,
          24,
          48,
          24,
          24,
          24,
          48,
          24,
          24,
          24,
          48,
          24,
          24,
          24,
          24,
          24,
          48,
          24,
          24,
          24,
          24,
          24,
          24,
          24,
          24,
          1035,
        ],
      );
      expect(
        command.serialize(),
        'sendir,1:1,123,40000,1,1,96,24,48,24,24,24,48,24,24,24,48,24,24,24,24,24,48,24,24,24,24,24,24,24,24,1035',
      );
    });
  });

  group('GcResponseLine parse', () {
    test('success response with module:port', () {
      final parsed = GcResponseLine.parse('IR,1:1,SENSOR');
      expect(parsed.kind, GcResponseKind.success);
      expect(parsed.name, 'IR');
      expect(parsed.address, const ModulePort(1, 1));
      expect(parsed.params, ['SENSOR']);
    });

    test('version response', () {
      final parsed = GcResponseLine.parse('version,0,3.2-12');
      expect(parsed.kind, GcResponseKind.success);
      expect(parsed.name, 'version');
      expect(parsed.address, isNull);
      expect(parsed.params, ['0', '3.2-12']);
    });

    test('sentinel completeir', () {
      final parsed = GcResponseLine.parse('completeir,1:1,123');
      expect(parsed.kind, GcResponseKind.sentinel);
      expect(parsed.name, 'completeir');
      expect(parsed.address, const ModulePort(1, 1));
      expect(parsed.params, ['123']);
    });

    test('sentinel endlistdevices', () {
      final parsed = GcResponseLine.parse('endlistdevices');
      expect(parsed.kind, GcResponseKind.sentinel);
      expect(parsed.name, 'endlistdevices');
    });

    test('sentinel endactive', () {
      final parsed = GcResponseLine.parse('endactive,1');
      expect(parsed.kind, GcResponseKind.sentinel);
      expect(parsed.name, 'endactive');
      expect(parsed.params, ['1']);
    });

    test('unsolicited statechange', () {
      final parsed = GcResponseLine.parse('statechange,3:2,1');
      expect(parsed.kind, GcResponseKind.unsolicited);
      expect(parsed.name, 'statechange');
      expect(parsed.address, const ModulePort(3, 2));
      expect(parsed.params, ['1']);
    });

    test('error lines are classified as errors', () {
      expect(GcResponseLine.parse('unknowncommand 21').isError, isTrue);
      expect(GcResponseLine.parse('ERR_1:1,014').isError, isTrue);
      expect(GcResponseLine.parse('ERR SL001').isError, isTrue);
    });
  });

  group('GcException parse — §5 examples', () {
    test('GC-100 not an IR port', () {
      final ex = GcException.parse('unknowncommand 21');
      expect(ex.code, GcErrorCode.notAnIrPort);
      expect(ex.rawCode, '21');
      expect(ex.family, ProductFamily.gc100);
    });

    test('iTach invalid port mode', () {
      final ex = GcException.parse('ERR_1:1,014');
      expect(ex.code, GcErrorCode.invalidPortMode);
      expect(ex.modulePort, '1:1');
      expect(ex.rawCode, '014');
      expect(ex.family, ProductFamily.iTach);
    });

    test('iTach no carriage return', () {
      final ex = GcException.parse('ERR_0:0,016');
      expect(ex.code, GcErrorCode.noCarriageReturn);
      expect(ex.modulePort, '0:0');
      expect(ex.rawCode, '016');
    });

    test('Flex invalid baud rate', () {
      final ex = GcException.parse('ERR SL001', family: ProductFamily.flex);
      expect(ex.code, GcErrorCode.invalidBaudRate);
      expect(ex.rawCode, 'SL001');
    });

    test('Global Connect invalid relay state', () {
      final ex = GcException.parse(
        'ERR RO002',
        family: ProductFamily.globalConnect,
      );
      expect(ex.code, GcErrorCode.invalidLogicalRelayState);
      expect(ex.rawCode, 'RO002');
    });
  });
}
