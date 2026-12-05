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
    final text = buf.toString();
    buf.clear();
    // Merge neighbours with identical style: fewer spans = faster text layout.
    if (spans.isNotEmpty) {
      final last = spans.last;
      if (last.color == color && last.bold == bold && last.italic == italic) {
        spans[spans.length - 1] = BioSpan(last.text + text, color, bold, italic);
        return;
      }
    }
    spans.add(BioSpan(text, color, bold, italic));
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
        final t = tag.toLowerCase();
        if (t == 'b' || t == 'i') {
          flush();
          if (t == 'b') {
            bold = true;
          } else {
            italic = true;
          }
          i = end + 1;
          continue;
        }
        // [C] (centre) and [U] (underline) are valid in-game tags: hide them.
        if (t == 'c' || t == 'u') {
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

final _spanCache = <String, List<BioSpan>>{};

/// Same as [parseBio] but remembers recent results, so cards that scroll out
/// and back in (or reappear after a tab switch) are not parsed again.
List<BioSpan> parseBioCached(String code) {
  final hit = _spanCache.remove(code);
  if (hit != null) {
    _spanCache[code] = hit; // keep most-recently-used last
    return hit;
  }
  final spans = parseBio(code);
  _spanCache[code] = spans;
  if (_spanCache.length > 400) _spanCache.remove(_spanCache.keys.first);
  return spans;
}
