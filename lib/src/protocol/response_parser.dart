import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';

/// Parsed classification of an incoming API line.
enum GcResponseKind {
  success,
  error,
  sentinel,
  unsolicited,
}

/// A single parsed line from the device.
class GcResponseLine {
  const GcResponseLine({
    required this.raw,
    required this.kind,
    this.name,
    this.address,
    this.params = const [],
  });

  final String raw;
  final GcResponseKind kind;
  final String? name;
  final ModulePort? address;
  final List<String> params;

  bool get isError => kind == GcResponseKind.error;
  bool get isSentinel => kind == GcResponseKind.sentinel;

  static final _unsolicitedPrefixes = {
    'statechange',
    'state',
    'sendir',
    'receiveIR',
    'CEC',
  };

  /// Parses [line] according to §4.1 response format.
  static GcResponseLine parse(String line, {ProductFamily? family}) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      return GcResponseLine(raw: line, kind: GcResponseKind.unsolicited);
    }

    if (_looksLikeError(trimmed, family)) {
      return GcResponseLine(
        raw: line,
        kind: GcResponseKind.error,
        name: trimmed,
      );
    }

    final parts = trimmed.split(',');
    final name = parts.first;

    if (name == 'endlistdevices' || name == 'busyir') {
      return GcResponseLine(
        raw: line,
        kind: GcResponseKind.sentinel,
        name: name,
        params: parts.length > 1 ? parts.sublist(1) : const [],
      );
    }

    if (name == 'completeir') {
      ModulePort? address;
      var paramStart = 1;
      if (parts.length > 1 && parts[1].contains(':')) {
        address = ModulePort.parse(parts[1]);
        paramStart = 2;
      }
      return GcResponseLine(
        raw: line,
        kind: GcResponseKind.sentinel,
        name: name,
        address: address,
        params:
            parts.length > paramStart ? parts.sublist(paramStart) : const [],
      );
    }

    if (name.startsWith('endactive')) {
      return GcResponseLine(
        raw: line,
        kind: GcResponseKind.sentinel,
        name: name,
        params: parts.length > 1 ? parts.sublist(1) : const [],
      );
    }

    if (_unsolicitedPrefixes.contains(name)) {
      return _parseFields(line, GcResponseKind.unsolicited);
    }

    return _parseFields(line, GcResponseKind.success);
  }

  static GcResponseLine _parseFields(String line, GcResponseKind kind) {
    final parts = line.split(',');
    final name = parts.first;
    ModulePort? address;
    var paramStart = 1;
    if (parts.length > 1 && parts[1].contains(':')) {
      address = ModulePort.parse(parts[1]);
      paramStart = 2;
    }
    return GcResponseLine(
      raw: line,
      kind: kind,
      name: name,
      address: address,
      params: parts.length > paramStart ? parts.sublist(paramStart) : const [],
    );
  }

  static bool _looksLikeError(String line, ProductFamily? family) {
    if (line.startsWith('unknowncommand ')) return true;
    if (line.startsWith('ERR_')) return true;
    if (line.startsWith('ERR ')) return true;
    return false;
  }
}
