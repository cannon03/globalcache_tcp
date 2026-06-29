import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:meta/meta.dart';

/// MAC address embedded in an AMXB UUID (`<Family>_<MAC12hex>_<Vendor>`).
@immutable
class MacAddress {
  const MacAddress(this.hex);

  /// Twelve uppercase hexadecimal digits without separators.
  final String hex;

  /// Colon-separated form (`00:0C:1E:0A:F4:E1`).
  String get formatted {
    final buffer = StringBuffer();
    for (var i = 0; i < hex.length; i += 2) {
      if (i > 0) buffer.write(':');
      buffer.write(hex.substring(i, i + 2));
    }
    return buffer.toString();
  }

  /// Extracts a MAC from a beacon UUID such as
  /// `GC100_000C1E0AF4E1_GlobalCache`.
  static MacAddress? tryParseFromUuid(String uuid) {
    final parts = uuid.split('_');
    if (parts.length < 2) return null;
    final candidate = parts[1].toUpperCase();
    if (candidate.length != 12 || !_isHex(candidate)) return null;
    return MacAddress(candidate);
  }

  static bool _isHex(String value) => RegExp(r'^[0-9A-F]+$').hasMatch(value);

  @override
  String toString() => formatted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MacAddress && hex == other.hex;

  @override
  int get hashCode => hex.hashCode;
}

/// Parsed AMXB UDP discovery beacon (Phase 10).
///
/// Example wire form:
/// `AMXB<-UUID=GC100_000C1E0AF4E1_GlobalCache><-SDKClass=Utility>...`
@immutable
class BeaconMessage {
  const BeaconMessage({
    required this.uuid,
    required this.sdkClass,
    required this.make,
    required this.model,
    required this.revision,
    required this.configName,
    required this.configUrl,
    required this.tags,
    required this.raw,
    this.macAddress,
    this.productFamily = ProductFamily.unknown,
  });

  final String uuid;
  final String sdkClass;
  final String make;
  final String model;
  final String revision;
  final String configName;
  final Uri configUrl;
  final MacAddress? macAddress;
  final ProductFamily productFamily;

  /// All parsed tag key/value pairs, including unknown future tags.
  final Map<String, String> tags;

  /// Original datagram payload.
  final String raw;

  /// Parses [raw] into a [BeaconMessage], or returns `null` if invalid.
  static BeaconMessage? tryParse(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('AMXB')) return null;

    final tags = _extractTags(trimmed);
    final uuid = tags['UUID'];
    final model = tags['Model'];
    final configUrlRaw = tags['Config-URL'];
    if (uuid == null || model == null || configUrlRaw == null) {
      return null;
    }

    Uri? configUrl;
    try {
      configUrl = Uri.parse(configUrlRaw);
    } on FormatException {
      return null;
    }

    return BeaconMessage(
      uuid: uuid,
      sdkClass: tags['SDKClass'] ?? '',
      make: tags['Make'] ?? '',
      model: model,
      revision: tags['Revision'] ?? '',
      configName: tags['Config-Name'] ?? '',
      configUrl: configUrl,
      macAddress: MacAddress.tryParseFromUuid(uuid),
      productFamily: ProductFamily.fromModelString(model),
      tags: tags,
      raw: trimmed,
    );
  }

  static Map<String, String> _extractTags(String raw) {
    final tags = <String, String>{};
    for (final match in RegExp(r'<([^>]*)>').allMatches(raw)) {
      var content = match.group(1)!;
      if (content.startsWith('-')) {
        content = content.substring(1);
      }
      final separator = content.indexOf('=');
      if (separator <= 0) continue;
      final key = content.substring(0, separator);
      final value = content.substring(separator + 1);
      tags[key] = value;
    }
    return tags;
  }

  @override
  String toString() =>
      'BeaconMessage(uuid=$uuid, model=$model, configUrl=$configUrl)';
}
