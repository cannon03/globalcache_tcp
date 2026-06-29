// Toggle a relay on a Global Caché device.
//
// Usage:
//   dart run relay_control.dart <host> [on|off]
//
// Example:
//   dart run relay_control.dart 192.168.1.70 on

import 'dart:io';

import 'package:globalcache_tcp/globalcache_tcp.dart';

Future<void> main(List<String> args) async {
  final host = args.isNotEmpty ? args.first : '192.168.1.70';
  final turnOn = args.length < 2 || args[1].toLowerCase() != 'off';

  final device = await GcDevice.connect(host);

  try {
    final relayModules = device.modules.where((m) => m.isRelay);
    if (relayModules.isEmpty) {
      stderr.writeln('No relay modules reported by device');
      exitCode = 1;
      return;
    }

    final module = relayModules.first;
    final address = ModulePort(module.module, 1);
    final state = turnOn ? RelayState.on1 : RelayState.off;

    await device.relay.setState(address, state);
    print('Relay ${address} set to ${state.name}');
  } finally {
    await device.close();
  }
}
