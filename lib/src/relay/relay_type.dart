/// Configurable logical relay types (§4.4.3, Appendix D).
enum RelayType {
  /// Single Position, Single Throw — footprint 1.
  spst,

  /// Single Position, Double Throw — footprint 2.
  spdt,

  /// Double Position, Double Throw — footprint 4.
  dpdt,

  /// Relay port disabled (unconfigured); prerequisite for reconfiguration.
  disabled,

  /// Response-only: port is occupied by another logical relay.
  unavailable;

  /// Wire-format name as returned by `get_RELAY` / `set_RELAY`.
  String get wireName => switch (this) {
        RelayType.spst => 'SPST',
        RelayType.spdt => 'SPDT',
        RelayType.dpdt => 'DPDT',
        RelayType.disabled => 'Disabled',
        RelayType.unavailable => 'Unavailable',
      };

  /// Whether this type may be sent in a `set_RELAY` request.
  ///
  /// [unavailable] is response-only and cannot be written.
  bool get isWritable => this != unavailable;

  /// Number of physical ports occupied by this logical relay type.
  int get footprint => switch (this) {
        RelayType.spst => 1,
        RelayType.spdt => 2,
        RelayType.dpdt => 4,
        RelayType.disabled => 1,
        RelayType.unavailable => 1,
      };

  /// Parses a `RELAY,<module>:<port>,<type>` response parameter.
  static RelayType parse(String value) {
    final normalized = value.trim();
    return switch (normalized) {
      'SPST' => RelayType.spst,
      'SPDT' => RelayType.spdt,
      'DPDT' => RelayType.dpdt,
      'Disabled' => RelayType.disabled,
      'Unavailable' => RelayType.unavailable,
      _ => throw FormatException('Unknown relay type: $value'),
    };
  }
}
