import 'package:globalcache_tcp/src/common/devices.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:meta/meta.dart';

/// Typed view of one module reported by [getdevices] (§4.3).
@immutable
class GcModule {
  const GcModule(this.descriptor);

  final GcModuleDescriptor descriptor;

  int get module => descriptor.module;
  int get portCount => descriptor.portCount;
  PortType get type => descriptor.type;
  String? get subtype => descriptor.subtype;

  /// Returns [port] as a wire address (`module:port`).
  ModulePort address(int port) {
    if (port < 1 || port > portCount) {
      throw RangeError.range(port, 1, portCount, 'port');
    }
    return ModulePort(module, port);
  }

  /// All valid port addresses for this module (`1` … [portCount]).
  Iterable<ModulePort> get addresses =>
      List.generate(portCount, (index) => address(index + 1));

  bool get isEthernet => type == PortType.ethernet;
  bool get isWifi => type == PortType.wifi;
  bool get isModule => type == PortType.module;
  bool get isIr => _irTypes.contains(type);
  bool get isSerial => type == PortType.serial;
  bool get isRelay => _relayTypes.contains(type);
  bool get isSensor => _sensorTypes.contains(type);
  bool get isHdmi => type == PortType.switch_;

  static const _irTypes = {
    PortType.ir,
    PortType.irBlaster,
    PortType.irTriport,
    PortType.irTriportBlaster,
  };

  static const _relayTypes = {
    PortType.relay,
    PortType.relaySensor,
  };

  static const _sensorTypes = {
    PortType.sensor,
    PortType.relaySensor,
  };

  @override
  String toString() => 'GcModule($descriptor)';
}
