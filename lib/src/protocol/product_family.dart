/// Global Caché product family (§1, compatibility matrices throughout spec).
enum ProductFamily {
  gc100,
  iTach,
  flex,
  globalConnect,
  unknown;

  /// Maximum simultaneous TCP API connections (§3).
  int get maxConnections => switch (this) {
        ProductFamily.gc100 => 1,
        ProductFamily.iTach => 8,
        ProductFamily.flex => 8,
        ProductFamily.globalConnect => 8,
        ProductFamily.unknown => 8,
      };

  /// Heuristic mapping from AMXB model string or config name.
  static ProductFamily fromModelString(String model) {
    final upper = model.toUpperCase();
    if (upper.startsWith('GC-100') || upper.startsWith('GC100')) {
      return ProductFamily.gc100;
    }
    if (upper.contains('IP2') ||
        upper.contains('WF2') ||
        upper.contains('ITACH')) {
      return ProductFamily.iTach;
    }
    if (upper.contains('FLC-') ||
        upper.contains('FLEX') ||
        upper.startsWith('710-2') ||
        upper.startsWith('710-3')) {
      return ProductFamily.flex;
    }
    if (upper.startsWith('710-4') || upper.contains('GLOBAL CONNECT')) {
      return ProductFamily.globalConnect;
    }
    return ProductFamily.unknown;
  }
}
