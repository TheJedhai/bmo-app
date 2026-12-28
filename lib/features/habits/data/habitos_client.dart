import 'dart:convert';

import 'package:http/http.dart' as http;

import 'habito.dart';

class HabitosApiException implements Exception {
  const HabitosApiException(this.statusCode, this.errorCode, this.message);

  final int statusCode;
  final String errorCode;
  final String message;

  @override
  String toString() => 'HabitosApiException($statusCode, $errorCode): $message';
}

/// REST de `/api/v1/habits` do bmo-server.
class HabitosClient {
  HabitosClient({required http.Client client, required String baseUrl})
      : _client = client,
        _baseUrl = baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _json = {'Content-Type': 'application/json'};

  Uri _u(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl/api/v1/habits$path').replace(queryParameters: query);

  Future<List<Habito>> hoje() async {
    final r = await _client.get(_u('/today'));
    _ok(r);
    return [
      for (final e in jsonDecode(r.body) as List<dynamic>) Habito.fromJson(e as Map<String, dynamic>),
    ];
  }

  Future<List<DiaHabitos>> semana({int dias = 7}) async {
    final r = await _client.get(_u('/week', {'days': '$dias'}));
    _ok(r);
    return [
      for (final e in jsonDecode(r.body) as List<dynamic>) DiaHabitos.fromJson(e as Map<String, dynamic>),
    ];
  }

  Future<Habito> _acao(int id, String acao, Map<String, dynamic> corpo) async {
    final r = await _client.post(_u('/$id/$acao'), headers: _json, body: jsonEncode(corpo));
    _ok(r);
    return Habito.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<Habito> marcar(int id, {int vezes = 1}) => _acao(id, 'check', {'times': vezes});

  Future<Habito> desmarcar(int id, {int vezes = 1}) => _acao(id, 'uncheck', {'times': vezes});

  Future<Habito> pular(int id, {bool pulado = true}) => _acao(id, 'skip', {'skipped': pulado});

  Future<void> criar(DadosHabito dados) async {
    final r = await _client.post(_u(''), headers: _json, body: jsonEncode({...dados.toJson(), 'personal': true}));
    _ok(r);
  }

  Future<void> editar(int id, DadosHabito dados) async {
    final r = await _client.patch(_u('/$id'), headers: _json, body: jsonEncode(dados.toJson()));
    _ok(r);
  }

  Future<void> apagar(int id) async {
    final r = await _client.delete(_u('/$id'));
    _ok(r);
  }

  Future<void> reordenar(List<int> ids) async {
    final r = await _client.post(_u('/reorder'), headers: _json, body: jsonEncode({'ids': ids}));
    _ok(r);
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
    throw HabitosApiException(r.statusCode, code, msg);
  }
}
