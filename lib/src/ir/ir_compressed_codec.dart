import 'package:globalcache_tcp/src/ir/ir_code.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';

/// Global Caché Compressed IR format codec (Appendix A).
abstract final class IrCompressedCodec {
  static const _symbols = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// Compresses [code] into a `sendir` command line string.
  ///
  /// Unique pulse-pairs are assigned uppercase letters; subsequent occurrences
  /// replace the pair (including comma) with the assigned symbol.
  static String compress(GcIrCode code, ModulePort address) {
    final pairToSymbol = <String, String>{};
    var nextSymbol = 0;

    final body = StringBuffer();
    for (final pair in code.pulsePairs) {
      final key = '${pair.on},${pair.off}';
      final existing = pairToSymbol[key];
      if (existing == null) {
        if (nextSymbol >= _symbols.length) {
          throw StateError('Too many unique pulse pairs for compressed format');
        }
        final symbol = _symbols[nextSymbol++];
        pairToSymbol[key] = symbol;
        body.write('${pair.on},${pair.off}');
      } else {
        body.write(existing);
      }
    }

    return 'sendir,$address,${code.id},${code.frequencyHz},'
        '${code.repeat},${code.offset},$body';
  }

  /// Decompresses a compressed or standard `sendir` line into [GcIrCode].
  static GcIrCode decompress(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('sendir,')) {
      throw FormatException('Not a sendir line: $line');
    }

    final parts = trimmed.split(',');
    if (parts.length < 6) {
      throw FormatException('Invalid sendir line: $line');
    }

    final address = ModulePort.parse(parts[1]);
    final id = int.parse(parts[2]);
    final frequencyHz = int.parse(parts[3]);
    final repeat = int.parse(parts[4]);
    final offset = int.parse(parts[5]);

    final timingParts = parts.sublist(6);
    if (timingParts.isEmpty) {
      throw FormatException('Missing pulse pairs in: $line');
    }

    // Standard format: comma-separated on/off counts with no symbol letters.
    final timingJoined = timingParts.join(',');
    if (!RegExp(r'[A-Z]').hasMatch(timingJoined)) {
      if (timingParts.length.isOdd) {
        throw FormatException('Uneven on/off pulse counts: $line');
      }
      final pairs = <IrPulsePair>[];
      for (var i = 0; i < timingParts.length; i += 2) {
        pairs.add(
          IrPulsePair(
            int.parse(timingParts[i]),
            int.parse(timingParts[i + 1]),
          ),
        );
      }
      return GcIrCode(
        id: id,
        frequencyHz: frequencyHz,
        repeat: repeat,
        offset: offset,
        pulsePairs: pairs,
        address: address,
      );
    }

    final timingBody = timingParts.join(',');
    final symbolToPair = <String, IrPulsePair>{};
    final pairs = <IrPulsePair>[];
    var nextSymbol = 0;
    var i = 0;

    while (i < timingBody.length) {
      final ch = timingBody[i];
      if (_isSymbol(ch)) {
        final pair = symbolToPair[ch];
        if (pair == null) {
          throw FormatException('Unknown compressed symbol: $ch');
        }
        pairs.add(pair);
        i++;
        continue;
      }

      final onComma = timingBody.indexOf(',', i);
      if (onComma < 0) {
        throw FormatException('Incomplete pulse pair in: $line');
      }
      final on = int.parse(timingBody.substring(i, onComma));
      final offEnd = _offEnd(timingBody, onComma + 1);
      final off = int.parse(timingBody.substring(onComma + 1, offEnd));
      final pair = IrPulsePair(on, off);
      pairs.add(pair);

      final key = '${pair.on},${pair.off}';
      if (!symbolToPair.containsValue(pair)) {
        if (nextSymbol >= _symbols.length) {
          throw StateError('Too many unique pulse pairs in compressed line');
        }
        symbolToPair[_symbols[nextSymbol++]] = pair;
      }
      symbolToPair.putIfAbsent(key, () => pair);

      i = offEnd;
    }

    return GcIrCode(
      id: id,
      frequencyHz: frequencyHz,
      repeat: repeat,
      offset: offset,
      pulsePairs: pairs,
      address: address,
    );
  }

  static int _offEnd(String body, int start) {
    for (var i = start; i < body.length; i++) {
      if (_isSymbol(body[i])) return i;
    }
    return body.length;
  }

  static bool _isSymbol(String ch) => ch.length == 1 && _symbols.contains(ch);
}
