import 'dart:math' as math;
import 'package:flutter/painting.dart' show Color;

/// Dart port of backend/internal/bio/generator.go. Keep both in sync: they
/// share the same golden test vectors (see test/bio_generator_test.dart).

class Rgb {
  const Rgb(this.r, this.g, this.b);
  final int r, g, b;

  static Rgb? tryParse(String s) {
    var h = s.trim();
    if (h.startsWith('#')) h = h.substring(1);
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(h)) return null;
    final v = int.parse(h, radix: 16);
    return Rgb((v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF);
  }

  static Rgb fromInt(int v) => Rgb((v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF);

  String get hex => '${_h(r)}${_h(g)}${_h(b)}';
  Color get color => Color.fromARGB(255, r, g, b);
  static String _h(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();

  @override
  bool operator ==(Object other) => other is Rgb && other.r == r && other.g == g && other.b == b;
  @override
  int get hashCode => Object.hash(r, g, b);
}

enum BioMode { gradient, cycle }

class BioOptions {
  const BioOptions({
    required this.text,
    required this.stops,
    this.mode = BioMode.gradient,
    this.segment = 0,
    this.bold = false,
    this.italic = false,
  });
  final String text;
  final List<Rgb> stops;
  final BioMode mode;
  final int segment; // 0 = auto-fit
  final bool bold, italic;
}

class GeneratedBio {
  const GeneratedBio(this.code, this.segment, this.length, this.fits);
  final String code;
  final int segment, length;
  final bool fits;
}

int bioLength(String s) => s.runes.length;

GeneratedBio generateBio(BioOptions o, {required int limit}) {
  if (o.segment > 0) return _result(o, o.segment, limit);
  var n = bioLength(o.text);
  if (n == 0) n = 1;
  for (var s = 1; s <= n; s++) {
    final r = _result(o, s, limit);
    if (r.fits) return r;
  }
  return _result(o, n, limit);
}

GeneratedBio _result(BioOptions o, int seg, int limit) {
  final code = _build(o, seg);
  final len = bioLength(code);
  return GeneratedBio(code, seg, len, len <= limit);
}

String _build(BioOptions o, int segment) {
  final b = StringBuffer();
  if (o.bold) b.write('[b]');
  if (o.italic) b.write('[i]');
  if (o.stops.isEmpty) {
    b.write(o.text);
    return b.toString();
  }
  final runes = o.text.runes.toList();
  final n = runes.length;
  Rgb? last;
  var seg = 0;
  for (var i = 0; i < n; i += segment) {
    final end = math.min(i + segment, n);
    final chunk = String.fromCharCodes(runes.sublist(i, end));
    if (chunk.trim().isEmpty) {
      b.write(chunk);
      continue;
    }
    final Rgb c;
    if (o.mode == BioMode.cycle) {
      c = o.stops[seg % o.stops.length];
    } else {
      final t = n > 1 ? (i + (end - i - 1) / 2) / (n - 1) : 0.0;
      c = _lerp(o.stops, t);
    }
    seg++;
    if (last == null || c != last) {
      b.write('[${c.hex}]');
      last = c;
    }
    b.write(chunk);
  }
  return b.toString();
}

Rgb _lerp(List<Rgb> stops, double t) {
  if (stops.length == 1 || t <= 0) return stops.first;
  if (t >= 1) return stops.last;
  final pos = t * (stops.length - 1);
  final i = pos.floor();
  final f = pos - i;
  final a = stops[i], b = stops[i + 1];
  int mix(int x, int y) => (x + (y - x) * f).round();
  return Rgb(mix(a.r, b.r), mix(a.g, b.g), mix(a.b, b.b));
}
