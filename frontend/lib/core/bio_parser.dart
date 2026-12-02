import 'package:flutter/painting.dart' show Color;

/// One run of text with a single colour/style, produced from a bio code.
class BioSpan {
  const BioSpan(this.text, this.color, this.bold, this.italic);
  final String text;
  final Color? color;
  final bool bold, italic;
}

final _hex6 = RegExp(r'^[0-9a-fA-F]{6}$');

/// Parses "[RRGGBB]", "[b]" and "[i]" tags into styled spans for rendering.
/// Unknown bracketed text is kept as plain text.
List<BioSpan> parseBio(String code) {
  final spans = <BioSpan>[];
  final buf = StringBuffer();
  Color? color;
  var bold = false, italic = false;

  void flush() {
    if (buf.isEmpty) return;
    spans.add(BioSpan(buf.toString(), color, bold, italic));
    buf.clear();
  }

  var i = 0;
  while (i < code.length) {
    if (code.codeUnitAt(i) == 0x5B) {
      final end = code.indexOf(']', i);
      if (end != -1 && end - i <= 7) {
        final tag = code.substring(i + 1, end);
        if (_hex6.hasMatch(tag)) {
          flush();
          color = Color(0xFF000000 | int.parse(tag, radix: 16));
          i = end + 1;
          continue;
        }
        if (tag == 'b' || tag == 'i') {
          flush();
          if (tag == 'b') {
            bold = true;
          } else {
            italic = true;
          }
          i = end + 1;
          continue;
        }
      }
    }
    buf.write(code[i]);
    i++;
  }
  flush();
  return spans;
}
