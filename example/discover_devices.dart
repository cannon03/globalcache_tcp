// Discover Global Caché devices via AMXB UDP beacons.
//
// Run against hardware on your LAN:
//   dart run discover_devices.dart
//
// Requires multicast routing to 239.255.250.250:9131.

import 'dart:io';

import 'package:globalcache_tcp/globalcache_tcp.dart';

Future<void> main() async {
  final listener = BeaconListener();
  await listener.start();

  print('Listening for Global Caché devices… (Ctrl+C to stop)');

  listener.events.listen((event) {
    final device = event.device;
    print('${event.type.name}: ${device.model} @ ${device.ipAddress} '
        '(${device.uuid})');
  });

  // Keep running until interrupted.
  await ProcessSignal.sigint.watch().first;
  await listener.dispose();
}
