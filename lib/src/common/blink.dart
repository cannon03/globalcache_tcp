import 'package:globalcache_tcp/src/protocol/command.dart';

/// Blink mode for the device power LED (§4.3 `blink`).
enum BlinkMode {
  disabled(0),
  enabled(1);

  const BlinkMode(this.value);
  final int value;
}

/// Builds a [blink] command (§4.3).
///
/// GC-100 only; the device sends no response.
GcCommand blinkCommand(BlinkMode mode) =>
    GcCommand('blink', params: [mode.value]);
