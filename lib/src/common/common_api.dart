import 'package:globalcache_tcp/src/common/blink.dart';
import 'package:globalcache_tcp/src/common/devices.dart';
import 'package:globalcache_tcp/src/common/net_config.dart';
import 'package:globalcache_tcp/src/common/version.dart';
import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/capabilities.dart';
import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';

/// Common commands shared across all product families (§4.3).
class CommonApi {
  CommonApi(this._dispatcher, {this.family});

  final RequestDispatcher _dispatcher;
  final ProductFamily? family;

  /// Retrieves device firmware version via [getversion] (§4.3).
  ///
  /// [module] is optional and used by GC-100 (`0|...|9`).
  Future<GcVersion> getVersion({int? module}) async {
    final command = module == null
        ? const GcCommand('getversion')
        : GcCommand('getversion', params: [module]);
    final response = await _dispatcher.send(command);
    return GcVersion.parse(response);
  }

  /// Enumerates device modules and ports via [getdevices] (§4.3).
  ///
  /// Response is multi-line, terminated by [endListDevicesSentinel].
  Future<List<GcModuleDescriptor>> getDevices() async {
    final lines = await _dispatcher.sendMulti(
      const GcCommand('getdevices'),
      isDone: (line) => line.trim() == endListDevicesSentinel,
    );
    return parseDeviceList(lines);
  }

  /// Enables or disables continuous power-LED blink (§4.3 `blink`).
  ///
  /// GC-100 only; no response is returned by the device.
  Future<void> blink(BlinkMode mode) async {
    if (family != null && !GcCapabilities.supportsBlink(family!)) {
      throw UnsupportedError('blink is not supported on $family');
    }
    await _dispatcher.sendNoResponse(blinkCommand(mode));
  }

  /// Reads network configuration via [get_NET] (§4.3).
  Future<NetworkConfig> getNetworkConfig(ModulePort address) async {
    final response = await _dispatcher.send(
      GcCommand('get_NET', address: address),
    );
    return NetworkConfig.parse(response);
  }

  /// Writes network configuration via [set_NET] (§4.3).
  ///
  /// Currently supported on GC-100 only (§4.3 note 1).
  Future<NetworkConfig> setNetworkConfig(NetworkConfig config) async {
    if (family != null && !GcCapabilities.supportsSetNetworkConfig(family!)) {
      throw UnsupportedError('set_NET is not supported on $family');
    }
    final response = await _dispatcher.send(
      GcCommand(
        'set_NET',
        address: config.address,
        params: config.toCommandParams(),
      ),
    );
    return NetworkConfig.parse(response);
  }
}
