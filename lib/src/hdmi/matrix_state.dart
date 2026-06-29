/// HDMI matrix input-to-output routing state (§4.4.5).
class MatrixPortState {
  const MatrixPortState({
    required this.inputPort,
    required this.linkedOutputPort,
  });

  /// Input port address (`1`..`N`).
  final int inputPort;

  /// Linked output port (`0` = disabled, `1`..`N` = active link).
  final int linkedOutputPort;

  /// Whether this input is disabled (not routed to any output).
  bool get isDisabled => linkedOutputPort == 0;

  /// Whether this input is actively linked to an output.
  bool get isLinked => linkedOutputPort > 0;
}
