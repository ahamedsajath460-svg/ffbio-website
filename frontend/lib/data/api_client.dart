import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class _Cancelled implements Exception {
  const _Cancelled();
}

/// Reads the bio library from static JSON files that are hosted next to the app
/// (`data/meta.json`, `data/s0.json`, `data/s1.json`, ...). There is no server or
/// database: search, category filter and paging all run on the device.
///
/// The files are produced by `backend/cmd/export`. Each shard holds a block of
/// bios in id order, so paging works like the old API: "give me bios with id >
/// cursor". The class keeps the same public methods as the former HTTP client.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;

  static const _maxCachedShards = 6;

  Meta? _meta;
  int _shardSize = 1000;
  int _shardCount = 0;
  int _call = 0; // newest listBios call wins; older scans stop early
  final LinkedHashMap<int, List<Bio>> _shards = LinkedHashMap<int, List<Bio>>();

  Future<Meta> meta() async {
    final cached = _meta;
    if (cached != null) return cached;
    final j = await _getJson('data/meta.json') as Map<String, dynamic>;
    _shardSize = (j['shardSize'] as num).toInt();
    _shardCount = (j['shards'] as num).toInt();
    final m = Meta.fromJson(j);
    _meta = m;
    return m;
  }

  Future<BioPage> listBios({String query = '', String? category, int? cursor, int limit = 30}) async {
    final call = ++_call;
    await meta();
    final q = query.toLowerCase();
    final after = cursor ?? 0;
    final items = <Bio>[];
    var shard = after ~/ _shardSize; // ids start at 1, so id `after + 1` lives in this shard

    while (shard < _shardCount) {
      final bios = await _shard(shard);
      if (call != _call) throw const _Cancelled();
      for (final b in bios) {
        if (b.id <= after) continue;
        if (category != null && b.category != category) continue;
        if (q.isNotEmpty && !b.plain.toLowerCase().contains(q)) continue;
        items.add(b);
        if (items.length > limit) break; // one extra item tells us another page exists
      }
      if (items.length > limit) break;
      shard++;
    }

    if (items.length > limit) {
      final page = items.sublist(0, limit);
      return BioPage(items: page, nextCursor: page.last.id);
    }
    return BioPage(items: items, nextCursor: null);
  }

  Future<List<Bio>> _shard(int index) async {
    final hit = _shards.remove(index);
    if (hit != null) {
      _shards[index] = hit; // move to most-recent position
      return hit;
    }
    final raw = await _getJson('data/s$index.json') as List;
    final bios = <Bio>[for (final b in raw) Bio.fromJson(b as Map<String, dynamic>)];
    _shards[index] = bios;
    while (_shards.length > _maxCachedShards) {
      _shards.remove(_shards.keys.first);
    }
    return bios;
  }

  Future<dynamic> _getJson(String path) async {
    final uri = Uri.base.resolve(path);
    try {
      final res = await _http.get(uri).timeout(const Duration(seconds: 40));
      if (res.statusCode != 200) {
        throw ApiException('Could not load data (${res.statusCode}).');
      }
      // Decode bytes explicitly: bios contain non-Latin symbols and the default charset can be latin1.
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on TimeoutException {
      throw ApiException('Loading took too long. Check your connection.');
    } on http.ClientException {
      throw ApiException('Cannot load data. Check your connection.');
    } on FormatException {
      throw ApiException('Data file is damaged.');
    }
  }

  void close() => _http.close();
}
