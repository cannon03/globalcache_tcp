import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/capabilities.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/serial/serial_config.dart';

/// Serial class configuration API (§4.4.2).
class SerialApi {
  SerialApi(this._dispatcher, {this.family});

  final RequestDispatcher _dispatcher;
  final ProductFamily? family;

  ModulePort _effectiveAddress(ModulePort address) => ModulePort(
        address.module,
        GcCapabilities.effectivePort(
            family ?? ProductFamily.unknown, address.port),
      );

  /// Reads serial port configuration via [get_SERIAL] (§4.4.2).
  Future<SerialConfig> getSerialConfig(ModulePort address) async {
    final effective = _effectiveAddress(address);
    final response = await _dispatcher.send(
      GcCommand('get_SERIAL', address: effective),
    );
    return SerialConfig.parse(response);
  }

  /// Writes serial port configuration via [set_SERIAL] (§4.4.2).
  Future<SerialConfig> setSerialConfig(SerialConfig config) async {
    final effective = _effectiveAddress(config.address);
    final response = await _dispatcher.send(
      GcCommand(
        'set_SERIAL',
        address: effective,
        params: config.toCommandParams(),
      ),
    );
    return SerialConfig.parse(response);
  }
}
