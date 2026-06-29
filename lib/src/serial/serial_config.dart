import 'package:meta/meta.dart';

import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Supported serial baud rates (§4.4.2).
enum SerialBaudRate {
  b300(300),
  b1200(1200),
  b2400(2400),
  b4800(4800),
  b9600(9600),
  b14400(14400),
  b19200(19200),
  b38400(38400),
  b57600(57600),
  b115200(115200);

  const SerialBaudRate(this.value);
  final int value;

  static SerialBaudRate parse(int value) => SerialBaudRate.values.firstWhere(
        (b) => b.value == value,
        orElse: () => throw FormatException('Unknown baud rate: $value'),
      );
}

/// Serial flow control mode (§4.4.2).
enum SerialFlowControl {
  none('FLOW_NONE'),
  hardware('FLOW_HARDWARE');

  const SerialFlowControl(this.wireValue);
  final String wireValue;

  static SerialFlowControl parse(String value) => switch (value) {
        'FLOW_NONE' => SerialFlowControl.none,
        'FLOW_HARDWARE' => SerialFlowControl.hardware,
        _ => throw FormatException('Unknown flow control: $value'),
      };
}

/// RS-485 duplex mode (§4.4.2, Flex FLC-SL-485).
enum SerialDuplex {
  half('DUPLEX_HALF'),
  full('DUPLEX_FULL');

  const SerialDuplex(this.wireValue);
  final String wireValue;

  static SerialDuplex parse(String value) => switch (value) {
        'DUPLEX_HALF' => SerialDuplex.half,
        'DUPLEX_FULL' => SerialDuplex.full,
        _ => throw FormatException('Unknown duplex mode: $value'),
      };
}

/// Serial parity mode (§4.4.2).
enum SerialParity {
  none('PARITY_NO'),
  odd('PARITY_ODD'),
  even('PARITY_EVEN');

  const SerialParity(this.wireValue);
  final String wireValue;

  static SerialParity parse(String value) => switch (value) {
        'PARITY_NO' => SerialParity.none,
        'PARITY_ODD' => SerialParity.odd,
        'PARITY_EVEN' => SerialParity.even,
        _ => throw FormatException('Unknown parity: $value'),
      };
}

/// Serial stop bit mode (§4.4.2).
enum SerialStopBits {
  one('STOPBITS_1'),
  two('STOPBITS_2');

  const SerialStopBits(this.wireValue);
  final String wireValue;

  static SerialStopBits parse(String value) => switch (value) {
        'STOPBITS_1' => SerialStopBits.one,
        'STOPBITS_2' => SerialStopBits.two,
        _ => throw FormatException('Unknown stop bits: $value'),
      };
}

/// Flex Link serial cable identifier (§4.4.2).
enum SerialCableId {
  rs232('CABLE_3'),
  rs485('CABLE_4');

  const SerialCableId(this.wireValue);
  final String wireValue;

  static SerialCableId parse(String value) => switch (value) {
        'CABLE_3' => SerialCableId.rs232,
        'CABLE_4' => SerialCableId.rs485,
        _ => throw FormatException('Unknown cable id: $value'),
      };
}

/// Serial port configuration from `SERIAL` response (§4.4.2).
@immutable
class SerialConfig {
  const SerialConfig({
    required this.address,
    required this.baudRate,
    this.flowControl,
    this.duplex,
    required this.parity,
    this.stopBits,
    this.cableId,
    required this.raw,
  });

  final ModulePort address;
  final SerialBaudRate baudRate;
  final SerialFlowControl? flowControl;
  final SerialDuplex? duplex;
  final SerialParity parity;
  final SerialStopBits? stopBits;
  final SerialCableId? cableId;
  final String raw;

  /// Flow control or duplex wire token (mutually exclusive per cable type).
  String get flowOrDuplexWire {
    if (flowControl != null) return flowControl!.wireValue;
    if (duplex != null) return duplex!.wireValue;
    throw StateError('SerialConfig requires flowControl or duplex');
  }

  /// Parses `SERIAL,<module>:<port>,...` (§4.4.2).
  static SerialConfig parse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'SERIAL' ||
        parsed.address == null ||
        parsed.params.length < 3) {
      throw FormatException('Invalid SERIAL response: $line');
    }

    final baudRate = SerialBaudRate.parse(int.parse(parsed.params[0]));
    final flowOrDuplex = parsed.params[1];
    final parity = SerialParity.parse(parsed.params[2]);

    SerialFlowControl? flowControl;
    SerialDuplex? duplex;
    if (flowOrDuplex.startsWith('FLOW_')) {
      flowControl = SerialFlowControl.parse(flowOrDuplex);
    } else if (flowOrDuplex.startsWith('DUPLEX_')) {
      duplex = SerialDuplex.parse(flowOrDuplex);
    } else {
      throw FormatException('Expected flow or duplex token: $flowOrDuplex');
    }

    SerialStopBits? stopBits;
    SerialCableId? cableId;
    if (parsed.params.length > 3) {
      stopBits = SerialStopBits.parse(parsed.params[3]);
    }
    if (parsed.params.length > 4) {
      cableId = SerialCableId.parse(parsed.params[4]);
    }

    return SerialConfig(
      address: parsed.address!,
      baudRate: baudRate,
      flowControl: flowControl,
      duplex: duplex,
      parity: parity,
      stopBits: stopBits,
      cableId: cableId,
      raw: line,
    );
  }

  List<Object> toCommandParams() {
    final params = <Object>[
      baudRate.value,
      flowOrDuplexWire,
      parity.wireValue,
    ];
    if (stopBits != null) params.add(stopBits!.wireValue);
    if (cableId != null) params.add(cableId!.wireValue);
    return params;
  }

  @override
  String toString() =>
      'SerialConfig($address, ${baudRate.value}, $flowOrDuplexWire, ${parity.wireValue})';
}
