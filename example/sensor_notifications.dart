// Enable TCP sensor change notifications on a Global Caché device.
//
// Usage:
//   dart run sensor_notifications.dart <host>
//
// Subscribes to unsolicited `state` lines on the command connection.

import 'dart:io';

import 'package:globalcache_tcp/globalcache_tcp.dart';

Future<void> main(List<String> args) async {
  final host = args.isNotEmpty ? args.first : '192.168.1.70';
  final device = await GcDevice.connect(host);

  try {
    final sensorModules = device.modules.where((m) => m.isSensor);
    if (sensorModules.isEmpty) {
      stderr.writeln('No sensor modules reported by device');
      exitCode = 1;
      return;
    }

    final module = sensorModules.first;
    final address = ModulePort(module.module, 1);

    final initial = await device.sensor.getSensorState(address, notify: true);
    print('Initial state: ${initial.name}');
    print('Waiting for change notifications (Ctrl+C to stop)…');

    final sub = device.sensor.stateChanges.listen((change) {
      print('Sensor ${change.module}:${change.port} → ${change.state}');
    });

    await ProcessSignal.sigint.watch().first;
    await sub.cancel();
  } finally {
    await device.close();
  }
}
