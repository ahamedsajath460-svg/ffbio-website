import '../data/models.dart';
import 'bio_generator.dart';
import 'config.dart';
import 'lib_data.dart';

/// One tab of the home screen (Trending, Premium, ... plus one per category).
class BioTab {
  const BioTab(this.id, this.label, this.title, this.subtitle, {this.category});
  final String id, label, title, subtitle;
  final LibCategory? category;
}

final List<BioTab> bioTabs = [
  const BioTab('trending', 'Trending', 'FREE FIRE NEW & TRENDING BIO CODE 2026',
      'New trending 2026 FF Bio Code with live colour preview.'),
  const BioTab('premium', 'Premium', 'PREMIUM FREE FIRE BIO CODE',
      'Framed multi-line premium bios with live colour preview.'),
  const BioTab('coloured', 'Premium Coloured', 'PREMIUM COLOURED FF BIO CODE',
      'Bold multi-colour gradient bios that stand out in the game.'),
  for (final c in libCategories)
    BioTab(c.slug, c.name, '${c.name.toUpperCase()} FREE FIRE BIO CODE',
        'Ready-made ${c.name} bios with live colour preview.',
        category: c),
];

/// Offline, deterministic bio library. Bio number N of a tab is always the same
/// bio, so "Load More" is just "build the next few indexes". No network needed.
class BioLibrary {
  static const maxPerTab = 240;
  static const _limit = AppConfig.defaultBioLimit;

  static final List<String> _allPhrases = [for (final c in libCategories) ...c.phrases];

  static const _frames = <List<String>>[
    ['━━━━━━━━', '%s', '━━━━━━━━'],
    ['▄▀▄▀▄▀▄▀', '%s', '▀▄▀▄▀▄▀▄'],
    ['✦ ━━━━ ✦', '%s', 'PRO Player'],
    ['┏━━━━━━┓', '%s', '┗━━━━━━┛'],
    ['★ ━━━ ★', '%s', '1M+ LIKES'],
    ['꧁༺━━━༻꧂', '%s', '꧁༺━━━༻꧂'],
    ['◥◣◢◤◥◣◢◤', '%s', '◢◤◥◣◢◤◥◣'],
    ['☠ ━━━━ ☠', '%s', 'NO MERCY'],
  ];

  static int _seed(String s) {
    var h = 7;
    for (final u in s.codeUnits) {
      h = (h * 31 + u) & 0x7fffffff;
    }
    return h;
  }

  static List<Rgb> _stops(List<int> colors) => [for (final c in colors) Rgb.fromInt(c)];

  /// Walks every combination exactly once (stride is coprime to [total]).
  static int _combo(BioTab tab, int index, int total, int stride) =>
      (index * stride + _seed(tab.id) % total) % total;

  static Bio bioAt(BioTab tab, int index) {
    switch (tab.id) {
      case 'premium':
        return _premium(tab, index);
      case 'coloured':
        return _coloured(tab, index);
      default:
        return _standard(tab, index);
    }
  }

  static Bio _standard(BioTab tab, int index) {
    final phrases = tab.category?.phrases ?? _allPhrases;
    final p = phrases.length, q = libPalettes.length, d = libDecors.length;
    final combo = _combo(tab, index, p * q * d, tab.category == null ? 7919 : 1009);
    final phrase = phrases[combo % p];
    final pal = libPalettes[(combo ~/ p) % q];
    final decor = libDecors[combo ~/ (p * q)];
    final style = (combo ~/ 3) % 5;
    final text = '${decor[0]}$phrase${decor[1]}';
    final g = generateBio(
      BioOptions(
        text: text,
        stops: _stops(pal.colors),
        mode: combo % 4 == 3 ? BioMode.cycle : BioMode.gradient,
        bold: style == 1,
        italic: style == 2,
      ),
      limit: _limit,
    );
    return Bio(id: _seed(tab.id) % 1000 * 100000 + index, category: tab.label, code: g.code, plain: text, length: g.length);
  }

  static Bio _premium(BioTab tab, int index) {
    final p = _allPhrases.length, q = libPalettes.length, f = _frames.length;
    final combo = _combo(tab, index, p * q * f, 7919);
    final phrase = _allPhrases[combo % p];
    final pal = libPalettes[(combo ~/ p) % q];
    final frame = _frames[combo ~/ (p * q)];
    final lines = [for (final l in frame) l.replaceAll('%s', phrase)];
    final code = _fitLines(lines, _stops(pal.colors));
    return Bio(id: _seed(tab.id) % 1000 * 100000 + index, category: tab.label, code: code, plain: phrase, length: bioLength(code));
  }

  static Bio _coloured(BioTab tab, int index) {
    final p = _allPhrases.length, q = libPalettes.length, d = libDecors.length;
    final combo = _combo(tab, index, p * q * d, 7919);
    final phrase = _allPhrases[combo % p];
    final palIndex = (combo ~/ p) % q;
    final pal = libPalettes[palIndex];
    final next = libPalettes[(palIndex + 7) % q];
    final decor = libDecors[combo ~/ (p * q)];
    final text = '${decor[0]}${phrase.toUpperCase()}${decor[1]}';
    final g = generateBio(
      BioOptions(text: text, stops: _stops([...pal.colors, next.colors.first]), bold: true),
      limit: _limit,
    );
    return Bio(id: _seed(tab.id) % 1000 * 100000 + index, category: tab.label, code: g.code, plain: phrase, length: g.length);
  }

  /// Colours every line with the same step size, picking the smallest step
  /// (smoothest gradient) for which the whole multi-line code fits the limit.
  static String _fitLines(List<String> lines, List<Rgb> stops) {
    var code = '';
    for (var s = 1; s <= 20; s++) {
      code = lines
          .map((l) => generateBio(BioOptions(text: l, stops: stops, segment: s), limit: 1000).code)
          .join('\n');
      if (bioLength(code) <= _limit) return code;
    }
    return code;
  }

  static Bio _variant(String text, int k, String label) {
    final q = libPalettes.length, d = libDecors.length;
    final seed = _seed(text);
    final pal = libPalettes[(seed + k * 7) % q];
    final decor = libDecors[(seed ~/ 3 + k * 5) % d];
    final shown = k == 0 ? text : '${decor[0]}$text${decor[1]}';
    final g = generateBio(
      BioOptions(text: shown, stops: _stops(pal.colors), bold: k % 4 == 3),
      limit: _limit,
    );
    return Bio(id: 0, category: label, code: g.code, plain: text, length: g.length);
  }

  /// Search: phrases that contain the query get a few colour variants each.
  /// If there are few matches, the query itself is turned into colour bios,
  /// so typing a name always gives something to copy.
  static List<Bio> search(String query, {int max = 36}) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final lower = q.toLowerCase();
    final out = <Bio>[];
    for (final phrase in _allPhrases) {
      if (!phrase.toLowerCase().contains(lower)) continue;
      for (var k = 0; k < 3 && out.length < max; k++) {
        out.add(_variant(phrase, k, 'Search'));
      }
    }
    if (out.length < max ~/ 2) {
      for (var k = 0; k < 16 && out.length < max; k++) {
        final b = _variant(q, k, 'Custom');
        if (b.length <= _limit) out.add(b);
      }
    }
    return out;
  }
}
