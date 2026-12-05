class Bio {
  Bio({required this.id, required this.category, required this.code, required this.plain, required this.length});

  /// A bio created in the generator.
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

  /// Lowercase text used by search, computed once per bio.
  late final String searchKey = plain.toLowerCase();

  Map<String, dynamic> toJson() =>
      {'id': id, 'category': category, 'code': code, 'plain': plain, 'length': length};
}
