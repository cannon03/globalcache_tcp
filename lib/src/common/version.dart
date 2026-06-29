import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Firmware version returned by [getversion] (§4.3).
class GcVersion {
  const GcVersion({
    required this.version,
    this.module,
    required this.raw,
  });

  /// Module address when present (GC-100, Flex, Global Connect).
  final int? module;

  /// Opaque firmware version string (family-specific naming).
  final String version;

  /// Unparsed response line.
  final String raw;

  /// Parses a [getversion] response line (§4.3).
  ///
  /// Supported wire formats:
  /// - `version,<module>,<version>` (GC-100, Flex, Global Connect)
  /// - `<version>` alone (iTach)
  static GcVersion parse(String line) {
    final trimmed = line.trim();
    final parsed = GcResponseLine.parse(trimmed);

    if (parsed.name == 'version') {
      if (parsed.params.length >= 2) {
        return GcVersion(
          module: int.tryParse(parsed.params[0]),
          version: parsed.params[1],
          raw: line,
        );
      }
      if (parsed.params.length == 1) {
        return GcVersion(version: parsed.params[0], raw: line);
      }
    }

    // iTach and some Flex devices return only the version string.
    return GcVersion(version: trimmed, raw: line);
  }

  @override
  String toString() =>
      module != null ? 'GcVersion($module, $version)' : 'GcVersion($version)';
}
