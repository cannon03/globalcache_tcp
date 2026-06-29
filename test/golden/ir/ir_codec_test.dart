import 'package:globalcache_tcp/src/ir/ir_code.dart';
import 'package:globalcache_tcp/src/ir/ir_compressed_codec.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:test/test.dart';

void main() {
  group('IrCompressedCodec — Appendix A', () {
    const address = ModulePort(1, 1);

    final standardCode = GcIrCode(
      id: 123,
      frequencyHz: 40000,
      repeat: 1,
      offset: 1,
      pulsePairs: const [
        IrPulsePair(4, 5),
        IrPulsePair(4, 5),
        IrPulsePair(8, 9),
        IrPulsePair(4, 5),
        IrPulsePair(8, 9),
        IrPulsePair(8, 9),
      ],
    );

    const standardLine = 'sendir,1:1,123,40000,1,1,4,5,4,5,8,9,4,5,8,9,8,9';

    const compressedLine = 'sendir,1:1,123,40000,1,1,4,5A8,9ABB';

    test('compress matches spec example', () {
      expect(IrCompressedCodec.compress(standardCode, address), compressedLine);
    });

    test('decompress standard sendir line', () {
      final code = IrCompressedCodec.decompress(standardLine);
      expect(code.id, 123);
      expect(code.frequencyHz, 40000);
      expect(code.pulsePairs, standardCode.pulsePairs);
    });

    test('decompress compressed sendir line', () {
      final code = IrCompressedCodec.decompress(compressedLine);
      expect(code.pulsePairs, standardCode.pulsePairs);
    });

    test('compress/decompress round-trip', () {
      final compressed = IrCompressedCodec.compress(standardCode, address);
      final restored = IrCompressedCodec.decompress(compressed);
      expect(restored.id, standardCode.id);
      expect(restored.frequencyHz, standardCode.frequencyHz);
      expect(restored.repeat, standardCode.repeat);
      expect(restored.offset, standardCode.offset);
      expect(restored.pulsePairs, standardCode.pulsePairs);
    });

    test('round-trip via GcIrCode.parse', () {
      final parsed = GcIrCode.parse(standardLine);
      final compressed = IrCompressedCodec.compress(parsed, address);
      final restored = IrCompressedCodec.decompress(compressed);
      expect(restored.pulsePairs, parsed.pulsePairs);
    });
  });

  group('GcIrCode validation — Appendix A', () {
    test('accepts spec sendir example', () {
      final code = GcIrCode.parse(
        'sendir,1:1,123,40000,1,1,96,24,48,24,24,24,48,24,24,24,48,24,24,24,24,24,48,24,24,24,24,24,24,24,24,1035',
      );
      expect(() => code.validate(), returnsNormally);
    });

    test('rejects frequency out of range', () {
      final code = GcIrCode(
        id: 1,
        frequencyHz: 10000,
        repeat: 1,
        offset: 1,
        pulsePairs: const [IrPulsePair(96, 24)],
      );
      expect(() => code.validate(), throwsArgumentError);
    });

    test('rejects even offset when repeat > 1', () {
      final code = GcIrCode(
        id: 1,
        frequencyHz: 40000,
        repeat: 2,
        offset: 2,
        pulsePairs: const [IrPulsePair(96, 24)],
      );
      expect(() => code.validate(), throwsArgumentError);
    });

    test('rejects pulse below 80µs minimum at frequency', () {
      final code = GcIrCode(
        id: 1,
        frequencyHz: 60000,
        repeat: 1,
        offset: 1,
        pulsePairs: const [IrPulsePair(4, 5)],
      );
      expect(() => code.validate(), throwsArgumentError);
      expect(GcIrCode.minimumPulseCount(60000), 5);
    });

    test('rejects uneven pulse counts on parse', () {
      expect(
        () => GcIrCode.parse('sendir,1:1,1,40000,1,1,96,24,48'),
        throwsFormatException,
      );
    });

    test('toSendIrCommand serializes parameters', () {
      final code = GcIrCode(
        id: 123,
        frequencyHz: 40000,
        repeat: 1,
        offset: 1,
        pulsePairs: const [IrPulsePair(96, 24)],
      );
      expect(
        code.toSendIrCommand(const ModulePort(1, 1)).serialize(),
        'sendir,1:1,123,40000,1,1,96,24',
      );
    });
  });
}
