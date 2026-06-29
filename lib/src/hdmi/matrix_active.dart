/// Active HDMI device detection from `getactive` (§4.4.5).
class MatrixActiveState {
  const MatrixActiveState({
    required this.module,
    required this.outputs,
    required this.inputs,
  });

  final int module;

  /// Output port → whether an active HDMI device is connected.
  final Map<int, bool> outputs;

  /// Input port → whether an active HDMI device is connected.
  final Map<int, bool> inputs;

  /// Whether [port] on the output side has an active device.
  bool isOutputActive(int port) => outputs[port] ?? false;

  /// Whether [port] on the input side has an active device.
  bool isInputActive(int port) => inputs[port] ?? false;
}

/// Parses a multi-line `getactive` response.
MatrixActiveState parseMatrixActiveResponse(List<String> lines) {
  if (lines.isEmpty) {
    throw FormatException('Empty getactive response');
  }

  final header = lines.first.split(',');
  if (header.first != 'active' || header.length < 2) {
    throw FormatException('Expected active header, got: ${lines.first}');
  }
  final module = int.parse(header[1]);

  final outputs = <int, bool>{};
  final inputs = <int, bool>{};
  var section = '';

  for (final line in lines.skip(1)) {
    final trimmed = line.trim();
    if (trimmed.startsWith('endactive')) break;

    if (trimmed == 'OUT:') {
      section = 'OUT';
      continue;
    }
    if (trimmed == 'IN:') {
      section = 'IN';
      continue;
    }

    final parts = trimmed.split(',');
    if (parts.length != 2) continue;

    final port = int.parse(parts[0]);
    final active = parts[1].trim().toLowerCase() == 'true';
    if (section == 'OUT') {
      outputs[port] = active;
    } else if (section == 'IN') {
      inputs[port] = active;
    }
  }

  return MatrixActiveState(
    module: module,
    outputs: outputs,
    inputs: inputs,
  );
}
