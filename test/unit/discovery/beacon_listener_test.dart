import 'dart:async';
import 'dart:io';

import 'package:globalcache_tcp/src/discovery/beacon_listener.dart';
import 'package:globalcache_tcp/src/discovery/discovered_device.dart';
import 'package:globalcache_tcp/src/transport/gc_datagram_socket.dart';
import 'package:test/test.dart';

import '../../fakes/fake_clock.dart';
import '../../fakes/fake_udp_socket.dart';

void main() {
  group('BeaconListener', () {
    const amxbExample =
        'AMXB<-UUID=GC100_000C1E0AF4E1_GlobalCache><-SDKClass=Utility>'
        '<-Make=GlobalCache><-Model=GC-100-12><-Revision=1.0.0>'
        '<Config-Name=GC-100><Config-URL=http://192.168.1.70>';

    late FakeClock clock;
    late FakeUdpSocket socket;
    late BeaconListener listener;

    Future<GcDatagramSocket> socketFactory({
      required InternetAddress multicastGroup,
      required int port,
      NetworkInterface? networkInterface,
    }) async {
      return socket;
    }

    setUp(() {
      clock = FakeClock(DateTime(2020, 1, 1, 12));
      socket = FakeUdpSocket();
      listener = BeaconListener(
        clock: clock,
        staleTimeout: const Duration(seconds: 90),
        socket: socket,
        socketFactory: socketFactory,
      );
    });

    tearDown(() async {
      await listener.dispose();
    });

    test('emits beacon and added event on first datagram', () async {
      await listener.start();

      final beacons = <dynamic>[];
      final events = <DiscoveryEvent>[];
      final beaconSub = listener.beacons.listen(beacons.add);
      final eventSub = listener.events.listen(events.add);

      socket.simulateDatagram(
        amxbExample,
        address: InternetAddress('192.168.1.70'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(beacons, hasLength(1));
      expect(beacons.first.model, 'GC-100-12');
      expect(events, hasLength(1));
      expect(events.first.type, DiscoveryEventType.added);
      expect(events.first.device.ipAddress.address, '192.168.1.70');

      await beaconSub.cancel();
      await eventSub.cancel();
    });

    test('updates existing device on repeat beacon', () async {
      await listener.start();

      final events = <DiscoveryEvent>[];
      final eventSub = listener.events.listen(events.add);

      socket.simulateDatagram(
        amxbExample,
        address: InternetAddress('192.168.1.70'),
      );
      socket.simulateDatagram(
        amxbExample,
        address: InternetAddress('192.168.1.70'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(events, hasLength(2));
      expect(events[0].type, DiscoveryEventType.added);
      expect(events[1].type, DiscoveryEventType.updated);
      expect(listener.devices, hasLength(1));

      await eventSub.cancel();
    });

    test('marks device lost after stale timeout', () async {
      await listener.start();

      final events = <DiscoveryEvent>[];
      final eventSub = listener.events.listen(events.add);

      socket.simulateDatagram(
        amxbExample,
        address: InternetAddress('192.168.1.70'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(listener.devices, hasLength(1));

      clock.advance(const Duration(seconds: 91));
      listener.checkStale();
      await Future<void>.delayed(Duration.zero);

      expect(listener.devices, isEmpty);
      expect(
          events.where((e) => e.type == DiscoveryEventType.lost), hasLength(1));

      await eventSub.cancel();
    });

    test('drops malformed datagrams via callback', () async {
      final malformed = <String>[];
      listener = BeaconListener(
        clock: clock,
        socket: socket,
        socketFactory: socketFactory,
        onMalformedDatagram: malformed.add,
      );
      await listener.start();

      socket.simulateDatagram('NOTAMXB');
      await Future<void>.delayed(Duration.zero);

      expect(malformed, ['NOTAMXB']);
      expect(listener.devices, isEmpty);
    });

    test('stop releases socket', () async {
      await listener.start();
      expect(listener.isListening, isTrue);
      await listener.stop();
      expect(listener.isListening, isFalse);
      expect(socket.isBound, isFalse);
    });
  });
}
