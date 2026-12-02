import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../data/api_client.dart';
import '../data/models.dart';

/// Drives the Browse tab: debounced search, category filter and cursor-based
/// lazy loading. Stale responses are dropped using a generation counter, and
/// the in-memory list is capped so very long sessions cannot exhaust memory.
class BrowseController extends ChangeNotifier {
  BrowseController(this._api);
  final ApiClient _api;

  static const pageSize = 30;
  static const maxItems = 1500; // keeps memory low on budget phones

  final List<Bio> items = [];
  Meta? meta;
  String query = '';
  String? category;
  bool loading = false;
  bool hasMore = true;
  String? error;

  int? _cursor;
  int _generation = 0;
  Timer? _debounce;
  bool _disposed = false;

  int get bioLimit => meta?.bioMaxLen ?? AppConfig.defaultBioLimit;
  bool get capped => items.length >= maxItems;

  Future<void> start() => refresh();

  void setQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final q = value.trim();
      if (q == query) return;
      query = q;
      refresh();
    });
  }

  void setCategory(String? slug) {
    if (slug == category) return;
    category = slug;
    refresh();
  }

  Future<void> refresh() async {
    _generation++;
    items.clear();
    _cursor = null;
    hasMore = true;
    error = null;
    loading = false;
    _notify();
    if (meta == null) unawaited(_loadMeta());
    await loadMore();
  }

  Future<void> loadMore() async {
    if (loading || !hasMore || capped) return;
    final gen = _generation;
    loading = true;
    error = null;
    _notify();
    try {
      final page = await _api.listBios(query: query, category: category, cursor: _cursor, limit: pageSize);
      if (gen != _generation) return;
      items.addAll(page.items);
      _cursor = page.nextCursor;
      hasMore = page.nextCursor != null;
    } catch (e) {
      if (gen != _generation) return;
      error = e.toString();
    } finally {
      if (gen == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> _loadMeta() async {
    try {
      meta = await _api.meta();
      _notify();
    } catch (_) {
      // optional data: categories simply stay hidden until the next refresh
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
