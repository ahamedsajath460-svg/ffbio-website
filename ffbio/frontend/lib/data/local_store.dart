import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';
import 'models.dart';

/// Offline favourites and copy history, persisted in the browser (localStorage
/// via shared_preferences). Items are stored in full, so they stay readable
/// with no network. Both lists are capped to bound memory and storage use.
class LocalStore extends ChangeNotifier {
  LocalStore._(this._prefs) {
    _favorites = _read(_favKey);
    _history = _read(_histKey);
    _favCodes = {for (final b in _favorites) b.code};
  }

  static const _favKey = 'fav_v1';
  static const _histKey = 'hist_v1';

  static Future<LocalStore> open() async => LocalStore._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  late List<Bio> _favorites;
  late List<Bio> _history;
  late Set<String> _favCodes;

  List<Bio> get favorites => _favorites;
  List<Bio> get history => _history;
  bool isFavorite(String code) => _favCodes.contains(code);

  /// Returns false if the favourites list is full.
  Future<bool> toggleFavorite(Bio bio) async {
    if (_favCodes.remove(bio.code)) {
      _favorites = _favorites.where((b) => b.code != bio.code).toList();
    } else {
      if (_favorites.length >= AppConfig.maxFavorites) return false;
      _favCodes.add(bio.code);
      _favorites = [bio, ..._favorites];
    }
    notifyListeners();
    await _write(_favKey, _favorites);
    return true;
  }

  Future<void> addHistory(Bio bio) async {
    final next = [bio, ..._history.where((b) => b.code != bio.code)];
    _history = next.length > AppConfig.maxHistory ? next.sublist(0, AppConfig.maxHistory) : next;
    notifyListeners();
    await _write(_histKey, _history);
  }

  Future<void> clearHistory() async {
    _history = [];
    notifyListeners();
    await _prefs.remove(_histKey);
  }

  List<Bio> _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return [for (final j in jsonDecode(raw) as List) Bio.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return []; // corrupted storage must never crash the app
    }
  }

  Future<void> _write(String key, List<Bio> list) async {
    try {
      await _prefs.setString(key, jsonEncode([for (final b in list) b.toJson()]));
    } catch (_) {
      // storage full or blocked (private mode): keep working in memory
    }
  }
}
