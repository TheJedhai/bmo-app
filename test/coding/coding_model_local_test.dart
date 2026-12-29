// Modelo local nas tarefas de coding: nomes, espera e o pedido de troca.
//
// Run:
//   flutter test test/coding/coding_model_local_test.dart

import 'dart:convert';

import 'package:bmo_app/features/coding/data/coding_client.dart';
import 'package:bmo_app/features/coding/data/models/coding_project.dart';
import 'package:bmo_app/features/coding/data/models/coding_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('nomes dos modelos', () {
    expect(codingModelLabel('flash'), 'DeepSeek flash');
    expect(codingModelLabel('local'), 'Modelo local, à noite');
    expect(codingModelLabel('local-agora'), 'Modelo local, agora');
    expect(codingModelLabel(null), '—');
    expect(codingModelLabel('outro'), 'outro');
    for (final m in kCodingModels) {
      expect(codingModelHint(m), isNotEmpty);
    }
  });

  test('a tarefa lê a espera do modelo local', () {
    final t = CodingTask.fromJson({
      'task_id': 3,
      'project_id': 1,
      'status': 'executando',
      'objective': 'x',
      'model': 'local',
      'waiting_local': 'noite',
    });
    expect(t.model, 'local');
    expect(t.waitingLocal, 'noite');
    final sem = CodingTask.fromJson({'task_id': 3, 'project_id': 1, 'status': 'executando'});
    expect(sem.waitingLocal, isNull);
  });

  test('trocar o modelo manda POST /model com o nome', () async {
    late http.Request pedido;
    final client = MockClient((request) async {
      pedido = request;
      return http.Response(
        jsonEncode({
          'task_id': 9,
          'project_id': 1,
          'status': 'executando',
          'objective': 'x',
          'model': 'local-agora',
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final coding = CodingClient(baseUrl: 'http://bmo', client: client);
    final t = await coding.setTaskModel(9, 'local-agora');
    expect(pedido.method, 'POST');
    expect(pedido.url.path, '/api/v1/coding/tasks/9/model');
    expect(jsonDecode(pedido.body), {'model': 'local-agora'});
    expect(t.model, 'local-agora');
  });

  test('o projeto lê o switch do modelo local', () {
    final p = CodingProject.fromJson({
      'id': 4,
      'name': 'bmo-server',
      'local_model': true,
      'local_when': 'noite',
      'local_reviewer': 'local',
    });
    expect(p.localModel, isTrue);
    expect(p.localWhen, 'noite');
    expect(p.localReviewer, 'local');
    final antigo = CodingProject.fromJson({'id': 5, 'name': 'x'});
    expect(antigo.localModel, isFalse);
    expect(antigo.localWhen, 'agora');
    expect(antigo.localReviewer, 'flash');
    expect(antigo.copyWith(localModel: true).localModel, isTrue);
  });
}
