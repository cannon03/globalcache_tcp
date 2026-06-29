import 'package:globalcache_tcp/src/transport/line_codec.dart';
import 'package:test/test.dart';

import '../../helpers.dart';

void main() {
  group('LineCodec', () {
    const codec = LineCodec();

    test('encode appends carriage return', () {
      expect(codec.encode('getversion'), 'getversion\r');
      expect(codec.encode('version,0,3.2-12'), 'version,0,3.2-12\r');
    });

    test('decode splits on CR and strips optional LF', () {
      expect(
        codec.decode('getversion\rversion,0,3.2-12\r'.codeUnits),
        ['getversion', 'version,0,3.2-12'],
      );
      expect(
        codec.decode('line\r\nnext\r'.codeUnits),
        ['line', 'next'],
      );
    });

    test('decode ignores empty segments', () {
      expect(codec.decode('\r\rgetversion\r'.codeUnits), ['getversion']);
    });

    test('splitBuffer incrementally assembles lines', () {
      var buffer = 'partial';
      var (lines, remainder) = codec.splitBuffer(buffer);
      expect(lines, isEmpty);
      expect(remainder, 'partial');

      buffer = remainder + ',line\rcomplete\rfrag';
      (lines, remainder) = codec.splitBuffer(buffer);
      expect(lines, ['partial,line', 'complete']);
      expect(remainder, 'frag');

      buffer = remainder + 'ment\r';
      (lines, remainder) = codec.splitBuffer(buffer);
      expect(lines, ['fragment']);
      expect(remainder, isEmpty);
    });

    test('round-trip encode/decode preserves line content', () {
      const golden = 'device,1,3 IR';
      final bytes = codec.encode(golden).codeUnits;
      expect(codec.decode(bytes), [golden]);
    });

    test('carriageReturn constant matches ASCII 13', () {
      expect(LineCodec.carriageReturn, 0x0d);
      expect(withCr('test'), 'test$cr');
    });
  });
}
