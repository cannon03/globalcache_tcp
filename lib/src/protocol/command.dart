import 'package:globalcache_tcp/src/protocol/module_port.dart';

/// Builds CR-terminated Unified TCP API command lines (§4.1).
class GcCommand {
  const GcCommand(this.name, {this.address, this.params = const []});

  final String name;
  final ModulePort? address;
  final List<Object> params;

  /// Serializes to a single line without carriage return.
  String serialize() {
    final parts = <String>[name];
    if (address != null) {
      parts.add(address.toString());
    }
    for (final param in params) {
      parts.add('$param');
    }
    return parts.join(',');
  }

  @override
  String toString() => serialize();
}
