class Bio {
  Bio({required this.id, required this.category, required this.code, required this.plain, required this.length});

  /// A bio created in the generator (not stored on the server).
  factory Bio.custom(String code, String plain) =>
      Bio(id: 0, category: 'custom', code: code, plain: plain, length: code.runes.length);

  factory Bio.fromJson(Map<String, dynamic> j) => Bio(
        id: (j['id'] as num).toInt(),
        category: j['category'] as String,
        code: j['code'] as String,
        plain: j['plain'] as String,
        length: (j['length'] as num).toInt(),
      );

  final int id;
  final String category, code, plain;
  final int length;

  Map<String, dynamic> toJson() =>
      {'id': id, 'category': category, 'code': code, 'plain': plain, 'length': length};
}

class Category {
  const Category({required this.slug, required this.name, required this.count});
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(slug: j['slug'] as String, name: j['name'] as String, count: (j['count'] as num).toInt());
  final String slug, name;
  final int count;
}

class Meta {
  const Meta({required this.bioMaxLen, required this.total, required this.categories});
  factory Meta.fromJson(Map<String, dynamic> j) => Meta(
        bioMaxLen: (j['bioMaxLen'] as num).toInt(),
        total: (j['total'] as num).toInt(),
        categories: [for (final c in j['categories'] as List) Category.fromJson(c as Map<String, dynamic>)],
      );
  final int bioMaxLen, total;
  final List<Category> categories;
}

class BioPage {
  const BioPage({required this.items, required this.nextCursor});
  factory BioPage.fromJson(Map<String, dynamic> j) => BioPage(
        items: [for (final b in j['items'] as List) Bio.fromJson(b as Map<String, dynamic>)],
        nextCursor: (j['nextCursor'] as num?)?.toInt(),
      );
  final List<Bio> items;
  final int? nextCursor;
}
