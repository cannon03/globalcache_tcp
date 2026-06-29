import 'package:globalcache_tcp/src/discovery/beacon_message.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:test/test.dart';

void main() {
  group('BeaconMessage', () {
    /// Exact AMXB example from the implementation plan / Phase 10 spec.
    const amxbExample =
        'AMXB<-UUID=GC100_000C1E0AF4E1_GlobalCache><-SDKClass=Utility>'
        '<-Make=GlobalCache><-Model=GC-100-12><-Revision=1.0.0>'
        '<Config-Name=GC-100><Config-URL=http://192.168.1.70>';

    test('parses exact AMXB example', () {
      final beacon = BeaconMessage.tryParse(amxbExample);
      expect(beacon, isNotNull);

      expect(beacon!.uuid, 'GC100_000C1E0AF4E1_GlobalCache');
      expect(beacon.sdkClass, 'Utility');
      expect(beacon.make, 'GlobalCache');
      expect(beacon.model, 'GC-100-12');
      expect(beacon.revision, '1.0.0');
      expect(beacon.configName, 'GC-100');
      expect(beacon.configUrl, Uri.parse('http://192.168.1.70'));
      expect(beacon.productFamily, ProductFamily.gc100);
      expect(beacon.raw, amxbExample);
    });

    test('extracts MAC address from UUID', () {
      final beacon = BeaconMessage.tryParse(amxbExample)!;
      expect(beacon.macAddress, isNotNull);
      expect(beacon.macAddress!.hex, '000C1E0AF4E1');
      expect(beacon.macAddress!.formatted, '00:0C:1E:0A:F4:E1');
    });

    test('preserves unknown tags in map', () {
      final beacon = BeaconMessage.tryParse(amxbExample)!;
      expect(beacon.tags['UUID'], 'GC100_000C1E0AF4E1_GlobalCache');
      expect(beacon.tags['Config-URL'], 'http://192.168.1.70');
    });

    test('returns null for non-AMXB payloads', () {
      expect(BeaconMessage.tryParse('NOTAMXB'), isNull);
      expect(BeaconMessage.tryParse(''), isNull);
    });

    test('returns null when required tags missing', () {
      expect(
        BeaconMessage.tryParse('AMXB<-SDKClass=Utility>'),
        isNull,
      );
    });

    test('MacAddress.tryParseFromUuid handles invalid patterns', () {
      expect(MacAddress.tryParseFromUuid('short'), isNull);
      expect(MacAddress.tryParseFromUuid('X_BADMAC_GlobalCache'), isNull);
    });
  });
}
