import 'package:globalcache_tcp/src/protocol/product_family.dart';

/// Client-side capability checks before sending commands.
class GcCapabilities {
  const GcCapabilities._();

  /// Whether [set_NET] is supported (§4.3 note: GC-100 only).
  static bool supportsSetNetworkConfig(ProductFamily family) =>
      family == ProductFamily.gc100;

  /// Whether [blink] is supported (§4.3).
  static bool supportsBlink(ProductFamily family) =>
      family == ProductFamily.gc100;

  /// Whether [set_RELAY] configurable relay types are supported (Appendix D).
  static bool supportsConfigurableRelays(ProductFamily family) =>
      family == ProductFamily.flex;

  /// Flex IR/serial commands always use port 1 (§4.4.1, §4.4.2).
  static int effectivePort(ProductFamily family, int port) =>
      family == ProductFamily.flex ? 1 : port;
}
