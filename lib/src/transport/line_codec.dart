/// CR-terminated line framing per Unified TCP API §4.1.
class LineCodec {
  const LineCodec();

  static const int carriageReturn = 0x0d;

  /// Encodes a command or response line with a trailing carriage return.
  String encode(String line) => '$line\r';

  /// Splits incoming bytes into complete lines terminated by `\r`.
  ///
  /// Tolerates an optional trailing `\n` after `\r`.
  List<String> decode(Iterable<int> bytes) {
    final text = String.fromCharCodes(bytes);
    return text
        .split('\r')
        .map((line) {
          if (line.startsWith('\n')) {
            line = line.substring(1);
          }
          if (line.endsWith('\n')) {
            line = line.substring(0, line.length - 1);
          }
          return line;
        })
        .where((line) => line.isNotEmpty)
        .toList();
  }

  /// Incrementally splits a growing buffer into complete lines.
  (List<String> lines, String remainder) splitBuffer(String buffer) {
    final lines = <String>[];
    var start = 0;
    while (true) {
      final index = buffer.indexOf('\r', start);
      if (index < 0) {
        return (lines, buffer.substring(start));
      }
      var line = buffer.substring(start, index);
      if (line.startsWith('\n')) {
        line = line.substring(1);
      }
      if (line.endsWith('\n')) {
        line = line.substring(0, line.length - 1);
      }
      if (line.isNotEmpty) {
        lines.add(line);
      }
      start = index + 1;
    }
  }
}
