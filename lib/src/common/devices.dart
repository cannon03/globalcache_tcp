import 'package:meta/meta.dart';

/// Port / module class reported by [getdevices] (§4.3).
enum PortType {
  ethernet,
  wifi,
  module,
  ir,
  serial,
  relay,
  sensor,
  relaySensor,
  irBlaster,
  irTriport,
  irTriportBlaster,
  switch_,
  unknown;

  /// Wire token before optional `_subtype` suffix.
  static PortType parse(String token) {
    const knownTypes = <String, PortType>{
      'ETHERNET': PortType.ethernet,
      'WIFI': PortType.wifi,
      'MODULE': PortType.module,
      'IR': PortType.ir,
      'SERIAL': PortType.serial,
      'RELAY': PortType.relay,
      'SENSOR': PortType.sensor,
      'RELAYSENSOR': PortType.relaySensor,
      'IR_BLASTER': PortType.irBlaster,
      'IRTRIPORT': PortType.irTriport,
      'IRTRIPORT_BLASTER': PortType.irTriportBlaster,
      'SWITCH': PortType.switch_,
    };

    if (knownTypes.containsKey(token)) {
      return knownTypes[token]!;
    }

    for (final entry in knownTypes.entries) {
      if (token.startsWith('${entry.key}_')) {
        return entry.value;
      }
    }

    return PortType.unknown;
  }
}

/// One module entry from a [getdevices] response (§4.3).
@immutable
class GcModuleDescriptor {
  const GcModuleDescriptor({
    required this.module,
    required this.portCount,
    required this.type,
    this.subtype,
    required this.raw,
  });

  final int module;
  final int portCount;
  final PortType type;

  /// Optional subtype suffix (e.g. `SPST_3A` on `RELAY_SPST_3A`).
  final String? subtype;
  final String raw;

  /// Parses `device,<module>,<ports> <type>[_subtype]` (§4.3).
  static GcModuleDescriptor parse(String line) {
    final trimmed = line.trim();
    final commaParts = trimmed.split(',');
    if (commaParts.length < 3 || commaParts[0] != 'device') {
      throw FormatException('Invalid device line: $line');
    }

    final module = int.parse(commaParts[1]);
    final rest = commaParts.sublist(2).join(',');
    final space = rest.indexOf(' ');
    if (space < 0) {
      throw FormatException('Missing port type in device line: $line');
    }

    final portCount = int.parse(rest.substring(0, space));
    final typeToken = rest.substring(space + 1).trim();

    PortType type = PortType.unknown;
    String? subtype;
    const knownTypes = [
      'IRTRIPORT_BLASTER',
      'IR_BLASTER',
      'RELAYSENSOR',
      'IRTRIPORT',
      'ETHERNET',
      'SERIAL',
      'MODULE',
      'SWITCH',
      'RELAY',
      'SENSOR',
      'WIFI',
      'IR',
    ];
    for (final known in knownTypes) {
      if (typeToken == known) {
        type = PortType.parse(known);
        break;
      }
      if (typeToken.startsWith('${known}_')) {
        type = PortType.parse(known);
        subtype = typeToken.substring(known.length + 1);
        break;
      }
    }
    if (type == PortType.unknown) {
      type = PortType.parse(typeToken);
    }

    return GcModuleDescriptor(
      module: module,
      portCount: portCount,
      type: type,
      subtype: subtype,
      raw: line,
    );
  }

  @override
  String toString() =>
      'GcModuleDescriptor($module, ports=$portCount, $type${subtype != null ? '_$subtype' : ''})';
}

/// Sentinel line terminating [getdevices] (§4.3).
const endListDevicesSentinel = 'endlistdevices';

/// Parses a multi-line [getdevices] response (§4.3).
List<GcModuleDescriptor> parseDeviceList(Iterable<String> lines) {
  final devices = <GcModuleDescriptor>[];
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed == endListDevicesSentinel) break;
    if (trimmed.startsWith('device,')) {
      devices.add(GcModuleDescriptor.parse(trimmed));
    }
  }
  return devices;
}
