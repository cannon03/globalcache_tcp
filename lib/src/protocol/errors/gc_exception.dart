import 'package:globalcache_tcp/src/protocol/product_family.dart';

/// Normalized error codes from Unified TCP API §5.
enum GcErrorCode {
  invalidCommandTimeout,
  invalidCommandUnknown,
  invalidCommandSyntax,
  invalidModuleAddress,
  invalidPortAddress,
  noCarriageReturn,
  notSupported,
  invalidParameter,
  settingsLocked,
  internal,
  invalidPortMode,
  invalidId,
  invalidFrequency,
  invalidRepeat,
  invalidOffset,
  invalidPulseCount,
  unevenPulseCounts,
  codeTooLong,
  outputPortBusy,
  notAnIrPort,
  inputPortBusy,
  inputPortOverflow,
  invalidBaudRate,
  invalidFlowControl,
  invalidParity,
  invalidStopBits,
  invalidDuplex,
  invalidGender,
  invalidLogicalRelayType,
  invalidLogicalRelayState,
  unsupportedOperation,
  logicalRelayDisabled,
  notASensorOrRelay,
  sensorCannotSendIr,
  invalidSensorNotifyPort,
  invalidSensorNotifyTime,
  sensorNotAvailable,
  invalidInputOutputSelection,
  cecFrameTooLarge,
  cecTransmitError,
  unknown,
}

/// Thrown when the device returns an API error (§5).
class GcException implements Exception {
  const GcException({
    required this.code,
    required this.rawLine,
    this.modulePort,
    this.rawCode,
    this.family,
  });

  final GcErrorCode code;
  final String rawLine;
  final String? rawCode;
  final String? modulePort;
  final ProductFamily? family;

  @override
  String toString() {
    final location = modulePort != null ? ' at $modulePort' : '';
    return 'GcException(${code.name}$location): $rawLine';
  }

  /// Parses a family-specific error line into [GcException].
  static GcException parse(String line, {ProductFamily? family}) {
    final trimmed = line.trim();

    if (trimmed.startsWith('unknowncommand ')) {
      final rawCode = trimmed.substring('unknowncommand '.length).trim();
      return GcException(
        code: _mapGc100Code(rawCode),
        rawLine: line,
        rawCode: rawCode,
        family: ProductFamily.gc100,
      );
    }

    if (trimmed.startsWith('ERR_')) {
      final body = trimmed.substring(4);
      final comma = body.indexOf(',');
      if (comma < 0) {
        return GcException(
          code: GcErrorCode.unknown,
          rawLine: line,
          family: ProductFamily.iTach,
        );
      }
      final modulePort = body.substring(0, comma);
      final rawCode = body.substring(comma + 1);
      return GcException(
        code: _mapITachCode(rawCode),
        rawLine: line,
        modulePort: modulePort,
        rawCode: rawCode,
        family: ProductFamily.iTach,
      );
    }

    if (trimmed.startsWith('ERR ')) {
      final rawCode = trimmed.substring(4).trim();
      final code = _mapFlexGcCode(rawCode);
      return GcException(
        code: code,
        rawLine: line,
        rawCode: rawCode,
        family: family ?? ProductFamily.flex,
      );
    }

    return GcException(
      code: GcErrorCode.unknown,
      rawLine: line,
      family: family,
    );
  }

  static GcErrorCode _mapGc100Code(String raw) => switch (raw) {
        '1' => GcErrorCode.invalidCommandTimeout,
        '3' => GcErrorCode.invalidModuleAddress,
        '4' => GcErrorCode.invalidPortAddress,
        '5' || '6' || '7' => GcErrorCode.sensorCannotSendIr,
        '8' => GcErrorCode.invalidOffset,
        '10' => GcErrorCode.unevenPulseCounts,
        '11' => GcErrorCode.unsupportedOperation,
        '12' => GcErrorCode.noCarriageReturn,
        '13' => GcErrorCode.notASensorOrRelay,
        '14' => GcErrorCode.invalidCommandUnknown,
        '15' => GcErrorCode.codeTooLong,
        '21' => GcErrorCode.notAnIrPort,
        _ => GcErrorCode.unknown,
      };

  static GcErrorCode _mapITachCode(String raw) => switch (raw) {
        '001' => GcErrorCode.invalidCommandUnknown,
        '002' => GcErrorCode.invalidModuleAddress,
        '003' => GcErrorCode.invalidPortAddress,
        '004' => GcErrorCode.invalidId,
        '005' => GcErrorCode.invalidFrequency,
        '006' => GcErrorCode.invalidRepeat,
        '007' => GcErrorCode.invalidOffset,
        '008' => GcErrorCode.invalidPulseCount,
        '010' => GcErrorCode.unevenPulseCounts,
        '014' => GcErrorCode.invalidPortMode,
        '016' => GcErrorCode.noCarriageReturn,
        '018' => GcErrorCode.notASensorOrRelay,
        '020' => GcErrorCode.codeTooLong,
        '023' => GcErrorCode.invalidParameter,
        '027' => GcErrorCode.settingsLocked,
        _ => GcErrorCode.unknown,
      };

  static GcErrorCode _mapFlexGcCode(String raw) => switch (raw) {
        '001' => GcErrorCode.invalidCommandUnknown,
        '002' => GcErrorCode.invalidCommandSyntax,
        '003' => GcErrorCode.invalidModuleAddress,
        '004' => GcErrorCode.noCarriageReturn,
        '005' => GcErrorCode.notSupported,
        '007' => GcErrorCode.internal,
        'IR001' => GcErrorCode.invalidId,
        'IR002' => GcErrorCode.invalidFrequency,
        'IR003' => GcErrorCode.invalidRepeat,
        'IR004' => GcErrorCode.invalidOffset,
        'IR005' => GcErrorCode.invalidPulseCount,
        'IR006' => GcErrorCode.unevenPulseCounts,
        'IR007' => GcErrorCode.codeTooLong,
        'IR008' => GcErrorCode.outputPortBusy,
        'IR020' => GcErrorCode.inputPortBusy,
        'IR021' => GcErrorCode.inputPortOverflow,
        'SL001' => GcErrorCode.invalidBaudRate,
        'SL002' => GcErrorCode.invalidFlowControl,
        'SL003' => GcErrorCode.invalidParity,
        'SL004' => GcErrorCode.invalidStopBits,
        'SL006' => GcErrorCode.invalidDuplex,
        'SL007' => GcErrorCode.invalidGender,
        'RO001' => GcErrorCode.invalidLogicalRelayType,
        'RO002' => GcErrorCode.invalidLogicalRelayState,
        'RO003' => GcErrorCode.unsupportedOperation,
        'RO004' => GcErrorCode.logicalRelayDisabled,
        'SI001' => GcErrorCode.sensorNotAvailable,
        'SI002' => GcErrorCode.invalidSensorNotifyPort,
        'SI003' => GcErrorCode.invalidSensorNotifyTime,
        'SW001' => GcErrorCode.invalidInputOutputSelection,
        'SW010' => GcErrorCode.cecFrameTooLarge,
        'SW011' => GcErrorCode.cecTransmitError,
        _ => GcErrorCode.unknown,
      };
}
