import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import 'models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;

  Future<Meta> meta() async => Meta.fromJson(await _get('/meta'));

  Future<BioPage> listBios({String query = '', String? category, int? cursor, int limit = 30}) async {
    final params = <String, String>{'limit': '$limit'};
    if (query.isNotEmpty) params['q'] = query;
    if (category != null) params['category'] = category;
    if (cursor != null) params['cursor'] = '$cursor';
    return BioPage.fromJson(await _get('/bios', params));
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? params]) async {
    final uri = Uri.base.resolve('${AppConfig.apiBase}$path').replace(queryParameters: params);
    try {
      final res = await _http.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 40));
      // Decode bytes explicitly: bios contain non-Latin symbols and the default charset can be latin1.
      final body = utf8.decode(res.bodyBytes);
      if (res.statusCode != 200) {
        var msg = 'Server error (${res.statusCode})';
        try {
          msg = (jsonDecode(body) as Map)['error']?.toString() ?? msg;
        } catch (_) {}
        throw ApiException(res.statusCode == 429 ? 'Too many requests - slow down a little.' : msg);
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw ApiException('Cannot reach the server. Check your connection.');
    } on FormatException {
      throw ApiException('Unexpected response from the server.');
    }
  }

  void close() => _http.close();
}
