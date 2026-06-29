import 'package:meta/meta.dart';

import 'package:globalcache_tcp/src/protocol/command.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// One on/off pulse pair in Global Caché IR format (Appendix A).
@immutable
class IrPulsePair {
  const IrPulsePair(this.on, this.off);

  final int on;
  final int off;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IrPulsePair && on == other.on && off == other.off;

  @override
  int get hashCode => Object.hash(on, off);

  @override
  String toString() => '($on, $off)';
}

/// Global Caché IR code value (Appendix A).
@immutable
class GcIrCode {
  const GcIrCode({
    required this.id,
    required this.frequencyHz,
    required this.repeat,
    required this.offset,
    required this.pulsePairs,
    this.address,
  });

  final int id;
  final int frequencyHz;
  final int repeat;
  final int offset;
  final List<IrPulsePair> pulsePairs;

  /// Optional module:port when parsed from a wire line.
  final ModulePort? address;

  /// Minimum pulse count for on/off at [frequencyHz] (80 µs minimum, Appendix A).
  static int minimumPulseCount(int frequencyHz) =>
      ((80 * frequencyHz) / 1000000).ceil();

  /// Validates IR code constraints (Appendix A).
  void validate({
    int minFrequencyHz = 15000,
    int maxFrequencyHz = 500000,
    int minRepeat = 1,
    int maxRepeat = 50,
    int minOffset = 1,
    int maxOffset = 383,
    int minPulse = 1,
    int maxPulse = 50000,
  }) {
    if (frequencyHz < minFrequencyHz || frequencyHz > maxFrequencyHz) {
      throw ArgumentError.value(
        frequencyHz,
        'frequencyHz',
        'out of range ($minFrequencyHz..$maxFrequencyHz)',
      );
    }
    if (repeat < minRepeat || repeat > maxRepeat) {
      throw ArgumentError.value(
        repeat,
        'repeat',
        'out of range ($minRepeat..$maxRepeat)',
      );
    }
    if (offset < minOffset || offset > maxOffset) {
      throw ArgumentError.value(
        offset,
        'offset',
        'out of range ($minOffset..$maxOffset)',
      );
    }
    if (repeat > 1 && offset.isEven) {
      throw ArgumentError.value(
        offset,
        'offset',
        'must be odd when repeat > 1 (Appendix A)',
      );
    }
    if (pulsePairs.isEmpty) {
      throw ArgumentError('pulsePairs must not be empty');
    }

    final minCount = minimumPulseCount(frequencyHz);
    for (final pair in pulsePairs) {
      for (final count in [pair.on, pair.off]) {
        if (count < minPulse || count > maxPulse) {
          throw ArgumentError.value(
            count,
            'pulse',
            'out of range ($minPulse..$maxPulse)',
          );
        }
        if (count < minCount) {
          throw ArgumentError(
            'Pulse count $count below minimum $minCount for ${frequencyHz}Hz '
            '(80µs minimum duration, Appendix A)',
          );
        }
      }
    }
  }

  /// Builds [sendir] command parameters (Appendix A).
  List<Object> toSendIrParams() {
    final params = <Object>[id, frequencyHz, repeat, offset];
    for (final pair in pulsePairs) {
      params.add(pair.on);
      params.add(pair.off);
    }
    return params;
  }

  /// Serializes to a [sendir] command for [address] (§4.4.1).
  GcCommand toSendIrCommand(ModulePort address) =>
      GcCommand('sendir', address: address, params: toSendIrParams());

  /// Parses `sendir,<module>:<port>,<ID>,<freq>,<repeat>,<offset>,...` (Appendix A).
  static GcIrCode parse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'sendir') {
      throw FormatException('Not a sendir line: $line');
    }
    if (parsed.address == null || parsed.params.length < 4) {
      throw FormatException('Invalid sendir line: $line');
    }

    final id = int.parse(parsed.params[0]);
    final frequencyHz = int.parse(parsed.params[1]);
    final repeat = int.parse(parsed.params[2]);
    final offset = int.parse(parsed.params[3]);
    final timing = parsed.params.sublist(4);
    if (timing.length.isOdd) {
      throw FormatException('Uneven on/off pulse counts: $line');
    }

    final pairs = <IrPulsePair>[];
    for (var i = 0; i < timing.length; i += 2) {
      pairs.add(IrPulsePair(int.parse(timing[i]), int.parse(timing[i + 1])));
    }

    return GcIrCode(
      id: id,
      frequencyHz: frequencyHz,
      repeat: repeat,
      offset: offset,
      pulsePairs: pairs,
      address: parsed.address,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GcIrCode &&
          id == other.id &&
          frequencyHz == other.frequencyHz &&
          repeat == other.repeat &&
          offset == other.offset &&
          _listEquals(pulsePairs, other.pulsePairs);

  @override
  int get hashCode => Object.hash(id, frequencyHz, repeat, offset, pulsePairs);

  static bool _listEquals(List<IrPulsePair> a, List<IrPulsePair> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
