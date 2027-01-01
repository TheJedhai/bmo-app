import 'dart:convert';

import 'package:bmo_app/core/identity/identity_state.dart';
import 'package:bmo_app/features/cadernos/data/caderno.dart';
import 'package:bmo_app/features/cadernos/data/caderno_client.dart';
import 'package:bmo_app/features/cadernos/data/caderno_providers.dart';
import 'package:bmo_app/features/cadernos/data/caderno_repository.dart';
import 'package:bmo_app/features/telinha/telas/pixel_noticias_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'caderno_dados_exemplo.dart';

class _RepoFalso extends CadernoRepository {
  _RepoFalso() : super(CadernoClient(client: MockClient((_) async => http.Response('[]', 200)), baseUrl: ''));

  final decisoes = <(int, DecisaoIdeia, String?)>[];

  @override
  Future<IdeiaCaderno> decidir(int cadernoId, int ideiaId, DecisaoIdeia acao, {String? motivo}) async {
    decisoes.add((ideiaId, acao, motivo));
    return ideiasExemplo.firstWhere((i) => i.id == ideiaId);
  }
}

Future<_RepoFalso> _abrir(WidgetTester tester, {Size tamanho = const Size(390, 844), int? cadernoId = 1}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _RepoFalso();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUserIdProvider.overrideWith((ref) => null),
      cadernoRepositoryProvider.overrideWithValue(repo),
      cadernosProvider.overrideWith((ref) async => [cadernoExemplo]),
      ideiasDoCadernoProvider.overrideWith((ref, id) async => ideiasExemplo),
      noitesDoCadernoProvider.overrideWith((ref) async => noitesExemplo),
      ideiaCompletaProvider.overrideWith((ref, chave) async => ideiasExemplo.firstWhere((i) => i.id == chave.ideia)),
    ],
    child: MaterialApp(home: Scaffold(body: PixelNoticiasScreen(cadernoId: cadernoId))),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return repo;
}

void main() {
  test('modelos leem a noite e a ficha resumida', () {
    final n = noitesExemplo.first;
    expect(n.noite, DateTime(2026, 12, 31));
    expect(n.estado, EstadoNoite.terminada);
    expect(n.passos, 6);
    expect(n.motivoFim, startsWith('parou porque'));
    final investigando = ideiasExemplo.firstWhere((i) => i.estado == EstadoIdeia.investigando);
    expect(investigando.ficha.resolvidas, 3);
    expect(investigando.ficha.total, 5);
    expect(cadernoExemplo.prontas, 2);
    final descartada = ideiasExemplo.firstWhere((i) => i.estado == EstadoIdeia.descartada);
    expect(descartada.motivoDoUsuario, isTrue);
  });

  test('cliente pede as noites e manda a decisão com o motivo', () async {
    final pedidos = <http.Request>[];
    final client = CadernoClient(
      baseUrl: 'http://bmo',
      client: MockClient((r) async {
        pedidos.add(r);
        if (r.url.path.endsWith('/noites')) return http.Response('[]', 200);
        return http.Response(jsonEncode({'id': 16, 'caderno_id': 1, 'titulo': 'X', 'resumo': '', 'origem_url': '', 'estado': 'descartada'}), 200);
      }),
    );
    await client.noites(dias: 3);
    expect(pedidos.last.url.toString(), 'http://bmo/api/v1/cadernos/noites?dias=3');
    final ideia = await client.decidir(1, 16, DecisaoIdeia.descartar, motivo: 'caro demais');
    expect(ideia.estado, EstadoIdeia.descartada);
    expect(pedidos.last.url.path, '/api/v1/cadernos/1/ideias/16/decisao');
    expect(jsonDecode(pedidos.last.body), {'acao': 'descartar', 'motivo': 'caro demais'});
    await client.decidir(1, 10, DecisaoIdeia.aceitar);
    expect(jsonDecode(pedidos.last.body), {'acao': 'aceitar'});
  });

  test('cliente devolve a mensagem de erro do servidor', () async {
    final client = CadernoClient(
      baseUrl: 'http://bmo',
      client: MockClient((_) async => http.Response(jsonEncode({'error': 'ideia_nao_pronta', 'message': 'Só uma ideia pronta pode ser aceita.'}), 409)),
    );
    expect(
      () => client.decidir(1, 12, DecisaoIdeia.aceitar),
      throwsA(isA<CadernoApiException>().having((e) => e.message, 'message', 'Só uma ideia pronta pode ser aceita.')),
    );
  });

  testWidgets('Notícias tem a ficha Caderno e ela mostra ideias e noites', (tester) async {
    await _abrir(tester, cadernoId: null);
    // Sem tecla nem lugar próprio: o caderno é uma ficha em Notícias.
    expect(find.text('Caderno · 2'), findsOneWidget);
    expect(find.text('PRONTAS PARA DECIDIR · 2'), findsNothing);
    await tester.tap(find.text('Caderno · 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('2 ideias para decidir'), findsOneWidget);
    expect(find.text('Marcar como lidas'), findsNothing);
    expect(find.text('PRONTAS PARA DECIDIR · 2'), findsOneWidget);
    expect(find.text('Idade de domínio'), findsOneWidget);
    final lista = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('3 de 5 perguntas resolvidas'), 200, scrollable: lista);
    await tester.scrollUntilVisible(find.text('NOVAS · 2'), 200, scrollable: lista);
    await tester.scrollUntilVisible(find.text('1 aceita · 1 descartada'), 200, scrollable: lista);
    await tester.scrollUntilVisible(find.text('A noite passada, de quarta para quinta (30 para 31/12)'), 200, scrollable: lista);
    // Voltar a um filtro de notícias fecha o caderno.
    await tester.tap(find.text('Todas'));
    await tester.pump();
    expect(find.text('PRONTAS PARA DECIDIR · 2'), findsNothing);
  });

  testWidgets('computador: caderno na lista da esquerda, noites ao lado', (tester) async {
    await _abrir(tester, tamanho: const Size(1280, 1000));
    expect(find.text('Pesquisa'), findsOneWidget);
    expect(find.text('Caderno'), findsOneWidget);
    expect(find.text('Últimas noites'), findsOneWidget);
    expect(find.text('PRONTAS PARA DECIDIR · 2'), findsOneWidget);
  });

  testWidgets('descartar pede o motivo e manda as palavras do usuário', (tester) async {
    final repo = await _abrir(tester, tamanho: const Size(1280, 1000));
    await tester.tap(find.text('Descartar').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Por que descartar?'), findsOneWidget);

    // Sem motivo não descarta.
    await tester.tap(find.widgetWithText(InkWell, 'Descartar').last);
    await tester.pump();
    expect(repo.decisoes, isEmpty);
    expect(find.text('Por que descartar?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'não quero mexer com domínio');
    await tester.tap(find.widgetWithText(InkWell, 'Descartar').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.decisoes, [(10, DecisaoIdeia.descartar, 'não quero mexer com domínio')]);
  });

  testWidgets('aceitar manda a decisão sem perguntar', (tester) async {
    final repo = await _abrir(tester, tamanho: const Size(1280, 1000));
    await tester.tap(find.text('Aceitar').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.decisoes, [(10, DecisaoIdeia.aceitar, null)]);
  });
}
