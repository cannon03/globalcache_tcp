import 'package:globalcache_tcp/src/protocol/module_port.dart';

/// CEC logical device addresses (§4.4.5, CEC specification).
enum CecLogicalAddress {
  tv(0x0),
  recordingDevice1(0x1),
  recordingDevice2(0x2),
  tuner1(0x3),
  playbackDevice1(0x4),
  audioSystem(0x5),
  tuner2(0x6),
  tuner3(0x7),
  playbackDevice2(0x8),
  recordingDevice3(0x9),
  tuner4(0xA),
  playbackDevice3(0xB),
  reserved12(0xC),
  reserved13(0xD),
  freeUse(0xE),
  broadcast(0xF);

  const CecLogicalAddress(this.value);

  final int value;

  /// Hex digit used in CEC message first byte.
  String get hexDigit => value.toRadixString(16).toUpperCase();
}

/// CEC transmit/receive acknowledgement (§4.4.5).
enum CecAck {
  /// Unicast message acknowledged.
  ack,

  /// Unicast message not acknowledged after retries.
  notAck,

  /// Broadcast message rejected (NACK).
  nack,

  /// Broadcast accepted with no explicit acknowledgement.
  none;

  /// Wire-format acknowledgement parameter, if any.
  String? get wireName => switch (this) {
        CecAck.ack => 'ACK',
        CecAck.notAck => '!ACK',
        CecAck.nack => 'NACK',
        CecAck.none => null,
      };

  static CecAck? parseOptional(String? value) {
    if (value == null || value.isEmpty) return CecAck.none;
    return switch (value.trim()) {
      'ACK' => CecAck.ack,
      '!ACK' => CecAck.notAck,
      'NACK' => CecAck.nack,
      _ => throw FormatException('Unknown CEC acknowledgement: $value'),
    };
  }
}

/// Colon-delimited ASCII hex CEC message (§4.4.5).
class CecMessage {
  CecMessage(this.bytes);

  /// Raw message bytes (N ≤ 16).
  final List<int> bytes;

  /// Creates from colon-delimited wire format, e.g. `40:04`.
  factory CecMessage.parse(String wire) {
    if (wire.trim().isEmpty) {
      throw FormatException('Empty CEC message');
    }
    final parts = wire.split(':');
    if (parts.isEmpty || parts.length > 16) {
      throw FormatException('CEC message must have 1..16 bytes: $wire');
    }
    final bytes = parts.map((part) {
      final value = int.tryParse(part.trim(), radix: 16);
      if (value == null || value < 0 || value > 0xFF) {
        throw FormatException('Invalid CEC byte: $part');
      }
      return value;
    }).toList();
    return CecMessage(bytes);
  }

  /// Colon-delimited uppercase hex wire format (two digits per byte).
  String get wireFormat => bytes
      .map((b) => b.toRadixString(16).toUpperCase().padLeft(2, '0'))
      .join(':');

  @override
  String toString() => 'CecMessage($wireFormat)';
}

/// A received CEC message in RX mode.
class CecRxMessage {
  const CecRxMessage({
    required this.outputPort,
    required this.message,
    this.acknowledge,
  });

  final ModulePort outputPort;
  final CecMessage message;
  final CecAck? acknowledge;

  /// Parses an unsolicited `CEC,<module>:<port>,RX,<message>[,<ack>]` line.
  static CecRxMessage? tryParse(String line) {
    final parts = line.split(',');
    if (parts.length < 4 || parts[0] != 'CEC' || parts[2] != 'RX') {
      return null;
    }
    if (!parts[1].contains(':')) return null;

    final address = ModulePort.parse(parts[1]);
    final message = CecMessage.parse(parts[3]);
    final ack = parts.length > 4 ? CecAck.parseOptional(parts[4]) : null;

    return CecRxMessage(
      outputPort: address,
      message: message,
      acknowledge: ack,
    );
  }
}
