import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/bio_generator.dart' show bioLength;
import '../core/bio_library.dart' show BioTab;
import 'models.dart';

/// One page of bios from the static JSON API.
class ApiPage {
  const ApiPage(this.bios, this.hasMore);
  final List<Bio> bios;
  final bool hasMore;
}

/// Loads bios from the GitHub Pages JSON API (no keys, no server).
///   {base}/bios/1.json            all bios, 24 per page
///   {base}/category/<slug>/1.json one category, page by page
///   {base}/all.json               everything in one file (used for search)
class BioApi {
  static const base = 'https://ahamedsajath460-svg.github.io/ffbio/api';
  static const _timeout = Duration(seconds: 15);
  static final _cache = <String, ApiPage>{};
  static Future<List<Bio>>? _all;

  static final _tags = RegExp(r'\[(?:[0-9a-fA-F]{6}|/?[bBiIuUcC])\]');
  static String stripTags(String code) => code.replaceAll(_tags, '');

  /// Which API path feeds a tab.
  static String sourceFor(BioTab tab) => tab.category == null ? 'bios' : 'category/${tab.category!.slug}';

  /// Premium / Premium Coloured are views over the full list.
  static bool accepts(BioTab tab, Bio b) {
    switch (tab.id) {
      case 'premium':
        return b.code.contains('\n');
      case 'coloured':
        return RegExp(r'\[[0-9a-fA-F]{6}\]').allMatches(b.code).map((m) => m.group(0)!.toUpperCase()).toSet().length >= 3;
      default:
        return true;
    }
  }

  static Future<dynamic> _getJson(String path) async {
    final res = await http.get(Uri.parse('$base/$path')).timeout(_timeout);
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return json.decode(utf8.decode(res.bodyBytes));
  }

  static Bio? _toBio(dynamic j, String category, int fallbackId) {
    String? code;
    String? plain;
    int? id, length;
    var cat = category;
    if (j is String) {
      code = j;
    } else if (j is Map) {
      final c = j['code'] ?? j['bio'] ?? j['text'];
      if (c is String) code = c;
      if (j['plain'] is String) plain = j['plain'] as String;
      if (j['id'] is num) id = (j['id'] as num).toInt();
      if (j['length'] is num) length = (j['length'] as num).toInt();
      if (j['category'] is String) cat = j['category'] as String;
      final cats = j['categories'];
      if (cats is List && cats.isNotEmpty && cats.first is String) cat = cats.first as String;
    }
    if (code == null || code.isEmpty) return null;
    return Bio(
      id: id ?? fallbackId,
      category: cat,
      code: code,
      plain: plain ?? stripTags(code),
      length: length ?? bioLength(code),
    );
  }

  static List<dynamic> _items(dynamic root) {
    if (root is List) return root;
    if (root is Map) {
      for (final k in const ['data', 'items', 'bios', 'list', 'results']) {
        if (root[k] is List) return root[k] as List;
      }
      for (final v in root.values) {
        if (v is List) return v;
      }
    }
    return const [];
  }

  /// Fetches page [page] (1-based). A missing page (404) means "no more".
  static Future<ApiPage> fetchPage(String source, int page) async {
    final key = '$source/$page';
    final hit = _cache[key];
    if (hit != null) return hit;
    final root = await _getJson('$source/$page.json');
    if (root == null) return const ApiPage([], false);
    final label = source.startsWith('category/') ? source.substring(9) : 'bio';
    final raw = _items(root);
    final bios = <Bio>[];
    for (var i = 0; i < raw.length; i++) {
      final b = _toBio(raw[i], label, page * 1000 + i);
      if (b != null) bios.add(b);
    }
    var more = bios.isNotEmpty;
    if (root is Map) {
      final pages = root['pages'] ?? root['totalPages'] ?? root['total_pages'];
      if (pages is num) more = page < pages;
      if (root['hasMore'] is bool) more = root['hasMore'] as bool;
      if (root.containsKey('next')) more = root['next'] != null && root['next'] != false;
    }
    final out = ApiPage(bios, more);
    _cache[key] = out;
    return out;
  }

  /// Every bio, loaded once (all.json) - for search.
  static Future<List<Bio>> all() => _all ??= _loadAll().catchError((Object e) {
        _all = null;
        throw e;
      });

  static Future<List<Bio>> _loadAll() async {
    final root = await _getJson('all.json');
    final raw = _items(root);
    final out = <Bio>[];
    // Convert in small chunks and give the browser a frame in between,
    // so a big library never freezes scrolling, typing or animations.
    for (var i = 0; i < raw.length; i++) {
      final b = _toBio(raw[i], 'bio', i + 1);
      if (b != null) {
        b.searchKey; // build the lowercase search key now, not while typing
        out.add(b);
      }
      if (i % 1500 == 1499) await Future<void>.delayed(Duration.zero);
    }
    return out;
  }
}
