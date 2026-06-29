/// Relay output state for `getstate` / `setstate` (§4.4.3).
enum RelayState {
  /// Off (open) — wire value `0`.
  off,

  /// On — SPST closed, or SPDT/DPDT first throw (wire value `1`).
  on1,

  /// On2 — SPDT/DPDT second throw/position (wire value `2`).
  on2;

  /// Numeric state value on the wire.
  int get wireValue => switch (this) {
        RelayState.off => 0,
        RelayState.on1 => 1,
        RelayState.on2 => 2,
      };

  /// Parses a `state,<module>:<port>,<state>` response parameter.
  static RelayState parse(String value) {
    return switch (value.trim()) {
      '0' => RelayState.off,
      '1' => RelayState.on1,
      '2' => RelayState.on2,
      _ => throw FormatException('Unknown relay state: $value'),
    };
  }
}

/// Optional pulse period for `setstate` (§4.4.3).
///
/// When [pulsePeriod] is set, the relay changes to [state] for that duration
/// before returning to its previously held state.
class RelayPulse {
  const RelayPulse({
    required this.state,
    this.pulsePeriod,
  });

  final RelayState state;

  /// Pulse duration in milliseconds (`1`..`4294967295`).
  final Duration? pulsePeriod;

  /// Validates and returns the wire-format period in milliseconds, if any.
  int? get wirePeriodMs {
    final period = pulsePeriod;
    if (period == null) return null;
    final ms = period.inMilliseconds;
    if (ms < 1 || ms > 4294967295) {
      throw ArgumentError.value(
        period,
        'pulsePeriod',
        'must be between 1 ms and 4294967295 ms',
      );
    }
    return ms;
  }
}
