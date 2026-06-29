/// IR port functional mode from [get_IR] / [set_IR] (§4.4.1).
enum IrPortMode {
  ir('IR'),
  bl2Blaster('BL2_BLASTER'),
  irNoCarrier('IR_NOCARRIER'),
  irBlaster('IR_BLASTER'),
  irTriport('IRTRIPORT'),
  irTriportBlaster('IRTRIPORT_BLASTER'),
  sensor('SENSOR'),
  sensorNotify('SENSOR_NOTIFY'),
  serial('SERIAL'),
  receiver('RECEIVER'),
  ledLighting('LED_LIGHTING');

  const IrPortMode(this.wireValue);
  final String wireValue;

  static IrPortMode parse(String value) {
    // iTach examples use BLASTER; map to IR_BLASTER.
    final normalized = value == 'BLASTER' ? 'IR_BLASTER' : value;
    return IrPortMode.values.firstWhere(
      (m) => m.wireValue == normalized,
      orElse: () => throw FormatException('Unknown IR port mode: $value'),
    );
  }
}
