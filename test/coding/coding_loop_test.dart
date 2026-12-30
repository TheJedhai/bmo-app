// Coding em loop: leitura da tarefa, chamadas do cliente e a rota.
//
// Run:
//   flutter test test/coding/coding_loop_test.dart

import 'dart:convert';

import 'package:bmo_app/core/navigation/app_router.dart';
import 'package:bmo_app/features/coding/data/coding_client.dart';
import 'package:bmo_app/features/coding/data/models/coding_loop_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _tarefa({String status = 'trabalhando'}) => {
      'id': 7,
      'project_id': 2,
      'objective': 'endpoint de hábitos da semana',
      'status': status,
      'quando': 'agora',
      'internet': false,
      'branch': 'bmo/loop-7',
      'rodada': 2,
      'max_rodadas': 3,
      'itens': [
        {'id': 1, 'titulo': 'rota', 'status': 'feito', 'origem': 'plano', 'rodada': 1, 'tentativas': 1, 'resumo': 'ok'},
        {'id': 2, 'titulo': 'faltou teste', 'status': 'pendente', 'origem': 'deepseek', 'rodada': 2, 'tentativas': 0},
      ],
      'itens_feitos': 1,
      'itens_travados': 0,
      'revisao': {
        'aprovado': false,
        'resumo': 'falta o teste',
        'o_que_fazer': [
          {'titulo': 'faltou teste', 'pedido': 'criar teste', 'checagem': ''},
        ],
        'custo_usd': 0.0012,
        'rodada': 1,
      },
      'revisoes': 1,
      'custo_usd': 0.0012,
      'ultimo_evento': 'item 2 começou',
      'erro': null,
      'esperando': null,
    };

void main() {
  test('lê a tarefa com itens e a conferência', () {
    final t = CodingLoopTask.fromJson(_tarefa());
    expect(t.id, 7);
    expect(t.itens, hasLength(2));
    expect(t.itens.last.origem, 'deepseek');
    expect(t.revisao!.aprovado, isFalse);
    expect(t.revisao!.oQueFazer, ['faltou teste']);
    expect(t.ativa, isTrue);
    expect(t.podeCancelar, isTrue);
    expect(t.podeJuntar, isFalse);
    expect(codingLoopStatusLabel('pronta'), 'Pronta para juntar');
  });

  test('estados mudam as ações', () {
    expect(CodingLoopTask.fromJson(_tarefa(status: 'pronta')).podeJuntar, isTrue);
    expect(CodingLoopTask.fromJson(_tarefa(status: 'travada')).podeContinuar, isTrue);
    expect(CodingLoopTask.fromJson(_tarefa(status: 'juntada')).ativa, isFalse);
    final sem = CodingLoopTask.fromJson({'id': 1, 'status': 'preparando'});
    expect(sem.revisao, isNull);
    expect(sem.itens, isEmpty);
  });

  test('cliente cria, lista e continua pelas rotas certas', () async {
    final pedidos = <http.Request>[];
    final c = CodingClient(
      baseUrl: 'http://x',
      client: MockClient((req) async {
        pedidos.add(req);
        if (req.method == 'GET' && req.url.path == '/api/v1/coding-loop/tasks') {
          return http.Response(jsonEncode([_tarefa()]), 200);
        }
        return http.Response(jsonEncode(_tarefa(status: 'trabalhando')), req.url.path.endsWith('/tasks') ? 201 : 200);
      }),
    );

    final criada = await c.createLoopTask(projectId: 2, objective: 'x', quando: 'noite', maxRodadas: 5);
    expect(criada.id, 7);
    expect(jsonDecode(pedidos.last.body), {
      'project_id': 2,
      'objective': 'x',
      'quando': 'noite',
      'internet': false,
      'max_rodadas': 5,
    });

    final lista = await c.listLoopTasks(projectId: 2);
    expect(lista, hasLength(1));
    expect(pedidos.last.url.queryParameters['project_id'], '2');

    await c.continueLoopTask(7, rodadas: 2);
    expect(pedidos.last.url.path, '/api/v1/coding-loop/tasks/7/continue');
    expect(jsonDecode(pedidos.last.body), {'rodadas': 2});

    await c.mergeLoopTask(7);
    expect(pedidos.last.url.path, '/api/v1/coding-loop/tasks/7/merge');
    await c.cancelLoopTask(7);
    expect(pedidos.last.url.path, '/api/v1/coding-loop/tasks/7/cancel');
  });

  test('erro do servidor vira CodingApiException', () async {
    final c = CodingClient(
      baseUrl: 'http://x',
      client: MockClient((_) async => http.Response(jsonEncode({'error': 'task_not_ready', 'message': 'não pronta'}), 409)),
    );
    expect(() => c.mergeLoopTask(1), throwsA(isA<CodingApiException>()));
  });

  test('rota /coding/:projectId/loop existe', () {
    final paths = [
      for (final route in appRoutes)
        if (route is GoRoute) route.path,
    ];
    expect(paths, contains('/coding/:projectId/loop'));
  });
}
