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
