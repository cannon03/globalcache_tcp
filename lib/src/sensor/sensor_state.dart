import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Bistate sensor input (§4.4.4).
enum SensorState {
  /// Off (open) — wire value `0`.
  off,

  /// On (closed) — wire value `1`.
  on;

  /// Numeric state value on the wire.
  int get wireValue => switch (this) {
        SensorState.off => 0,
        SensorState.on => 1,
      };

  /// Whether the sensor contact is closed.
  bool get isClosed => this == SensorState.on;

  /// Parses a `state,<module>:<port>,<state>` response parameter.
  static SensorState parse(String value) {
    return switch (value.trim()) {
      '0' => SensorState.off,
      '1' => SensorState.on,
      _ => throw FormatException('Unknown sensor state: $value'),
    };
  }

  /// Parses a full `state` or `statechange` notification line.
  static SensorState? tryParseLine(String line) {
    final change = StateChange.tryParse(line);
    if (change == null) return null;
    return parse(change.state);
  }

  /// Converts a [StateChange] from TCP notify mode into [SensorState].
  static SensorState fromStateChange(StateChange change) => parse(change.state);

  /// Parses a `state,<module>:<port>,<state>` success response.
  static SensorState parseResponse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'state' || parsed.params.isEmpty) {
      throw FormatException('Expected state response, got: $line');
    }
    return parse(parsed.params.first);
  }
}
