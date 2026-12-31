import 'dart:convert';

import 'package:http/http.dart' as http;

import 'caderno.dart';

class CadernoApiException implements Exception {
  const CadernoApiException(this.statusCode, this.errorCode, this.message);

  final int statusCode;
  final String errorCode;
  final String message;

  @override
  String toString() => 'CadernoApiException($statusCode, $errorCode): $message';
}

/// REST de `/api/v1/cadernos` do bmo-server.
class CadernoClient {
  CadernoClient({required http.Client client, required String baseUrl})
      : _client = client,
        _baseUrl = baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _json = {'Content-Type': 'application/json'};

  Uri _u(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl/api/v1/cadernos$path').replace(queryParameters: query);

  List<dynamic> _lista(http.Response r) {
    _ok(r);
    return jsonDecode(r.body) as List<dynamic>;
  }

  Future<List<Caderno>> cadernos() async => [
        for (final e in _lista(await _client.get(_u(''))))
          Caderno.fromJson(e as Map<String, dynamic>),
      ];

  Future<List<IdeiaCaderno>> ideias(int cadernoId) async => [
        for (final e in _lista(await _client.get(_u('/$cadernoId/ideias'))))
          IdeiaCaderno.fromJson(e as Map<String, dynamic>),
      ];

  Future<IdeiaCaderno> ideia(int cadernoId, int ideiaId) async {
    final r = await _client.get(_u('/$cadernoId/ideias/$ideiaId'));
    _ok(r);
    return IdeiaCaderno.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<List<NoiteCaderno>> noites({int dias = 7}) async => [
        for (final e in _lista(await _client.get(_u('/noites', {'dias': '$dias'}))))
          NoiteCaderno.fromJson(e as Map<String, dynamic>),
      ];

  Future<IdeiaCaderno> decidir(int cadernoId, int ideiaId, DecisaoIdeia acao, {String? motivo}) async {
    final r = await _client.post(
      _u('/$cadernoId/ideias/$ideiaId/decisao'),
      headers: _json,
      body: jsonEncode({'acao': acao.api, 'motivo': ?motivo}),
    );
    _ok(r);
    return IdeiaCaderno.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  void _ok(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) return;
    var code = 'unknown';
    var msg = r.body;
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) {
        code = d['error'] as String? ?? code;
        msg = d['message'] as String? ?? msg;
      }
    } catch (_) {
      // corpo não é JSON
    }
    throw CadernoApiException(r.statusCode, code, msg);
  }
}
