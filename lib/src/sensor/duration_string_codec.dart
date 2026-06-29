/// Encodes and decodes sensor-notify debounce duration strings (§4.4.4).
///
/// Valid range: `10us`..`1s`. If no unit suffix is present, seconds (`s`)
/// are assumed. The device default when omitted is 100 ms.
class DurationStringCodec {
  const DurationStringCodec._();

  static const minDebounce = Duration(microseconds: 10);
  static const maxDebounce = Duration(seconds: 1);
  static const defaultDebounce = Duration(milliseconds: 100);

  /// Parses a debounce string such as `500us`, `100ms`, or `1s`.
  ///
  /// A bare number without a suffix is interpreted as seconds.
  static Duration parse(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Empty debounce value');
    }

    final match = RegExp(r'^(\d+)(us|ms|s)?$').firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid debounce format: $value');
    }

    final amount = int.parse(match.group(1)!);
    final unit = match.group(2) ?? 's';

    final duration = switch (unit) {
      'us' => Duration(microseconds: amount),
      'ms' => Duration(milliseconds: amount),
      's' => Duration(seconds: amount),
      _ => throw FormatException('Unknown debounce unit: $unit'),
    };

    if (duration < minDebounce || duration > maxDebounce) {
      throw FormatException(
        'Debounce $value out of range (${format(minDebounce)}..${format(maxDebounce)})',
      );
    }
    return duration;
  }

  /// Formats [duration] using the most compact valid unit suffix.
  static String format(Duration duration) {
    if (duration < minDebounce || duration > maxDebounce) {
      throw ArgumentError.value(
        duration,
        'duration',
        'must be between ${format(minDebounce)} and ${format(maxDebounce)}',
      );
    }

    if (duration.inMicroseconds % 1000000 == 0) {
      return '${duration.inSeconds}s';
    }
    if (duration.inMicroseconds % 1000 == 0) {
      return '${duration.inMilliseconds}ms';
    }
    return '${duration.inMicroseconds}us';
  }

  /// Parses an optional debounce parameter from a `SENSORNOTIFY` response.
  ///
  /// Returns [defaultDebounce] when [value] is null or empty.
  static Duration parseOptional(String? value) {
    if (value == null || value.trim().isEmpty) {
      return defaultDebounce;
    }
    return parse(value);
  }
}
