// Send an IR code to a Global Caché device.
//
// Usage:
//   dart run send_ir_code.dart <host>
//
// Example (GC-100-12 style):
//   dart run send_ir_code.dart 192.168.1.70

import 'dart:io';

import 'package:globalcache_tcp/globalcache_tcp.dart';

Future<void> main(List<String> args) async {
  final host = args.isNotEmpty ? args.first : '192.168.1.70';
  final device = await GcDevice.connect(host, family: ProductFamily.gc100);

  try {
    final modules = device.modules.where((m) => m.isIr);
    if (modules.isEmpty) {
      stderr.writeln('No IR modules reported by device');
      exitCode = 1;
      return;
    }

    final module = modules.first;
    final address = ModulePort(module.module, 1);

    // Minimal valid code: 40 kHz, one pulse pair (spec Appendix A).
    final code = GcIrCode(
      id: 1,
      frequencyHz: 40000,
      repeat: 1,
      offset: 1,
      pulsePairs: const [IrPulsePair(500, 500)],
    );

    final echoedId = await device.ir.sendIr(address, code);
    print('IR sent, echoed id: $echoedId');
  } finally {
    await device.close();
  }
}
