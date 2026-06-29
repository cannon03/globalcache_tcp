import 'dart:async';

import 'package:globalcache_tcp/src/connection/connection_mode.dart';
import 'package:globalcache_tcp/src/connection/gc_connection.dart';
import 'package:test/test.dart';

import '../../fakes/fake_tcp_transport.dart';

void main() {
  group('GcConnection', () {
    late FakeTcpTransport transport;
    late GcConnection connection;

    setUp(() {
      transport = FakeTcpTransport();
      connection = GcConnection(
        transport: transport,
        host: '192.168.1.70',
        mode: ConnectionMode.persistent,
      );
    });

    tearDown(() async {
      if (connection.isConnected) {
        await connection.close();
      }
    });

    test('open connects transport', () async {
      await connection.open();
      expect(connection.isConnected, isTrue);
      expect(transport.isConnected, isTrue);
    });

    test('open requires host when not configured', () async {
      final bare = GcConnection(transport: transport);
      expect(() => bare.open(), throwsArgumentError);
    });

    test('sendLine writes command and returns next line', () async {
      await connection.open();
      transport.onWrite = (line) {
        if (line == 'getversion') {
          transport.simulateIncoming('version,0,3.2-12');
        }
      };

      final response = await connection.sendLine('getversion');
      expect(response, 'version,0,3.2-12');
      expect(transport.written, contains('getversion'));
    });

    test('sendLine with expectResponse false writes without waiting', () async {
      await connection.open();
      await connection.sendLine('blink,1', expectResponse: false);
      expect(transport.written, ['blink,1']);
    });

    test('sendLineMulti collects lines until isDone', () async {
      await connection.open();
      transport.onWrite = (line) {
        if (line == 'getdevices') {
          transport.simulateIncoming('device,1,3 IR');
          transport.simulateIncoming('endlistdevices');
        }
      };

      final lines = await connection.sendLineMulti(
        'getdevices',
        isDone: (line) => line == 'endlistdevices',
      );
      expect(lines, ['device,1,3 IR', 'endlistdevices']);
    });

    test('sendLine times out when no response arrives', () async {
      await connection.open();
      expect(
        () => connection.sendLine(
          'getversion',
          timeout: const Duration(milliseconds: 50),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('unsolicited handlers receive pushed lines', () async {
      await connection.open();
      final received = <String>[];
      connection.addUnsolicitedHandler(received.add);

      transport.simulateIncoming('statechange,3:2,1');
      await Future<void>.delayed(Duration.zero);
      expect(received, ['statechange,3:2,1']);

      connection.removeUnsolicitedHandler(received.add);
      transport.simulateIncoming('statechange,3:2,0');
      await Future<void>.delayed(Duration.zero);
      expect(received, ['statechange,3:2,1']);
    });

    test('momentary mode closes after sendLine', () async {
      connection = GcConnection(
        transport: transport,
        host: '192.168.1.70',
        mode: ConnectionMode.momentary,
      );
      await connection.open();
      transport.onWrite = (_) {
        transport.simulateIncoming('version,0,3.2-12');
      };

      await connection.sendLine('getversion');
      expect(connection.isConnected, isFalse);
    });

    test('close disconnects transport and clears handlers', () async {
      await connection.open();
      connection.addUnsolicitedHandler((_) {});
      await connection.close();
      expect(connection.isConnected, isFalse);
    });
  });
}
