import 'dart:async';

import 'package:globalcache_tcp/src/transport/line_codec.dart';
import 'package:test/test.dart';

import '../../fakes/fake_tcp_transport.dart';

void main() {
  group('FakeTcpTransport', () {
    late FakeTcpTransport transport;

    setUp(() {
      transport = FakeTcpTransport();
    });

    tearDown(() async {
      if (transport.isConnected) {
        await transport.close();
      }
    });

    test('connect sets isConnected', () async {
      expect(transport.isConnected, isFalse);
      await transport.connect('192.168.1.70');
      expect(transport.isConnected, isTrue);
    });

    test('writeLine records outgoing lines without CR', () async {
      await transport.connect('192.168.1.70');
      transport.writeLine('getversion');
      expect(transport.written, ['getversion']);
    });

    test('writeLine throws when not connected', () {
      expect(() => transport.writeLine('getversion'), throwsStateError);
    });

    test('simulateIncoming delivers lines to stream', () async {
      await transport.connect('192.168.1.70');
      final lines = <String>[];
      final sub = transport.lines.listen(lines.add);

      transport.simulateIncoming('version,0,3.2-12');
      await Future<void>.delayed(Duration.zero);
      expect(lines, ['version,0,3.2-12']);

      await sub.cancel();
    });

    test('simulateIncomingBytes decodes CR-framed bytes', () async {
      await transport.connect('192.168.1.70');
      final lines = <String>[];
      final sub = transport.lines.listen(lines.add);

      transport.simulateIncomingBytes(
        const LineCodec().encode('getdevices').codeUnits +
            const LineCodec().encode('endlistdevices').codeUnits,
      );
      await Future<void>.delayed(Duration.zero);
      expect(lines, ['getdevices', 'endlistdevices']);

      await sub.cancel();
    });

    test('onWrite callback fires for each writeLine', () async {
      await transport.connect('192.168.1.70');
      final observed = <String>[];
      transport.onWrite = observed.add;

      transport.writeLine('blink,1');
      transport.writeLine('getversion');

      expect(observed, ['blink,1', 'getversion']);
    });

    test('close clears connected state', () async {
      await transport.connect('192.168.1.70');
      await transport.close();
      expect(transport.isConnected, isFalse);
    });

    test('request/response round-trip mirrors TCP session', () async {
      await transport.connect('192.168.1.70');
      transport.onWrite = (line) {
        if (line == 'getversion') {
          transport.simulateIncoming('version,0,3.2-12');
        }
      };

      final responseCompleter = Completer<String>();
      transport.lines.listen((line) {
        if (!responseCompleter.isCompleted) {
          responseCompleter.complete(line);
        }
      });

      transport.writeLine('getversion');
      expect(await responseCompleter.future, 'version,0,3.2-12');
      expect(transport.written.single, 'getversion');
    });
  });
}
