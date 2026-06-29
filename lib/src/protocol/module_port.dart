import 'package:meta/meta.dart';

/// Addressable module and port on a Global Caché device.
///
/// Wire format: `<module>:<port>` (§4.1).
@immutable
class ModulePort {
  const ModulePort(this.module, this.port);

  final int module;
  final int port;

  @override
  String toString() => '$module:$port';

  static ModulePort parse(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      throw FormatException('Invalid module:port address: $value');
    }
    return ModulePort(int.parse(parts[0]), int.parse(parts[1]));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModulePort && module == other.module && port == other.port;

  @override
  int get hashCode => Object.hash(module, port);
}
