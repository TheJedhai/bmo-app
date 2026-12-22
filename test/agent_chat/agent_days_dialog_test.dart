// Janela "Conversas dos dias", busca, virada do dia e ponto de não lido.
//
// Run:
//   flutter test test/agent_chat/agent_days_dialog_test.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:bmo_app/core/events/events_provider.dart';
import 'package:bmo_app/core/identity/identity_state.dart';
import 'package:bmo_app/core/theme/bmo_theme.dart';
import 'package:bmo_app/features/agent_chat/data/agent_chat_client.dart';
import 'package:bmo_app/features/agent_chat/data/agent_event.dart';
import 'package:bmo_app/features/agent_chat/data/agent_message.dart';
import 'package:bmo_app/features/agent_chat/data/agent_session.dart';
import 'package:bmo_app/features/agent_chat/providers/agent_chat_providers.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_days_dialog.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_session_list.dart';
import 'package:bmo_app/features/routines/data/routines_client.dart';
import 'package:bmo_app/features/routines/providers/routines_providers.dart';

class _FakeRoutineConfig extends RoutineConfig {
  final String dayRoll;

  _FakeRoutineConfig(this.dayRoll);

  @override
  Future<RoutineSettings> build() async => RoutineSettings(
        dayRoll: dayRoll,
        quietEnd: '10:00',
        weatherLat: 0,
        weatherLon: 0,
        weatherPlace: '',
        sections: const {},
      );
}

class _FakeClient extends AgentChatClient {
  _FakeClient({List<AgentSession>? daily, List<AgentSession>? chat})
      : daily = daily ?? const [],
        chat = chat ?? const [],
        super(client: http.Client(), baseUrl: 'http://fake');

  List<AgentSession> daily;
  List<AgentSession> chat;
  bool failDaily = false;
  Completer<List<AgentSession>>? dailyGate;
  final readCalls = <String>[];

  @override
  Future<AgentSession> ensureDailySession() async => AgentSession(
        id: 'TODAY',
        title: 'hoje',
        kind: 'daily',
        day: DateTime.now(),
      );

  @override
  Future<List<AgentSession>> listSessions({
    int? projectId,
    String kind = 'chat',
  }) async {
    if (kind == 'daily') {
      if (failDaily) {
        throw const AgentChatException(500, 'error', 'falha');
      }
      final gate = dailyGate;
      if (gate != null) return List.of(await gate.future);
      return List.of(daily);
    }
    return List.of(chat);
  }

  @override
  Future<List<AgentMessage>> fetchMessages(String sessionId) async => const [];

  @override
  Future<void> markSessionRead(String sessionId) async {
    readCalls.add(sessionId);
  }

  @override
  Stream<AgentEvent> sendTurn({
    String? sessionId,
    String? message,
    Map<String, AgentApprovalInput>? approvals,
    String channel = 'app',
    int? projectId,
  }) async* {}

  @override
  Future<void> cancel(String sessionId) async {}
}

AgentSession _daily(String id, DateTime day, {bool unread = false}) =>
    AgentSession(
      id: id,
      title: 'título $id',
      kind: 'daily',
      day: day,
      unread: unread,
    );

ProviderContainer _container(_FakeClient client, {String dayRoll = '04:00'}) {
  final container = ProviderContainer(
    overrides: [
      agentChatClientProvider.overrideWithValue(client),
      agentChatPollIntervalProvider.overrideWithValue(Duration.zero),
      eventsStreamProvider.overrideWith((ref) => const Stream.empty()),
      routineConfigProvider.overrideWith(() => _FakeRoutineConfig(dayRoll)),
    ],
  );
  container.read(currentUserIdProvider.notifier).state = 1;
  return container;
}

Widget _dialogHost(
  ProviderContainer container, {
  String? selectedId,
  void Function(AgentSession?)? onResult,
}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: BmoTheme.themeData,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  final result = await showDialog<AgentSession>(
                    context: context,
                    builder: (_) => AgentDaysDialog(selectedId: selectedId),
                  );
                  onResult?.call(result);
                },
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );

Future<void> _openDialog(
  WidgetTester tester,
  ProviderContainer container, {
  String? selectedId,
  void Function(AgentSession?)? onResult,
}) async {
  await tester.pumpWidget(
    _dialogHost(container, selectedId: selectedId, onResult: onResult),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

Finder _dialog() => find.byType(AgentDaysDialog);

void main() {
  late _FakeClient client;
  late ProviderContainer container;

  setUp(() {
    client = _FakeClient();
    container = _container(client);
  });

  tearDown(() {
    container.dispose();
  });

  test('virada do dia respeita day_roll', () {
    expect(
      currentDailyDate(DateTime(2026, 12, 22, 3, 59), '04:00'),
      DateTime(2026, 12, 21),
    );
    expect(
      currentDailyDate(DateTime(2026, 12, 22, 4, 0), '04:00'),
      DateTime(2026, 12, 22),
    );
    expect(
      currentDailyDate(DateTime(2026, 12, 22, 1, 0), '00:00'),
      DateTime(2026, 12, 22),
    );
  });

  testWidgets('agrupa por mês do mais novo para o mais antigo e usa day', (
    tester,
  ) async {
    client.daily = [
      _daily('D15', DateTime(2026, 12, 15)),
      _daily('D08', DateTime(2026, 12, 8)),
      _daily('D20', DateTime(2026, 11, 20)),
    ];
    await _openDialog(tester, container);

    expect(find.text('Conversas dos dias'), findsOneWidget);
    expect(find.text('Dezembro de 2026'), findsOneWidget);
    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsOneWidget);
    expect(find.text('Sexta, 20'), findsOneWidget);
    expect(find.textContaining('título'), findsNothing);

    final decY = tester.getTopLeft(find.text('Dezembro de 2026')).dy;
    final novY = tester.getTopLeft(find.text('Novembro de 2026')).dy;
    final d15Y = tester.getTopLeft(find.text('Terça, 15')).dy;
    final d20Y = tester.getTopLeft(find.text('Sexta, 20')).dy;
    expect(decY, lessThan(d15Y));
    expect(d15Y, lessThan(decY + 200));
    expect(d15Y, lessThan(novY));
    expect(novY, lessThan(d20Y));
  });

  testWidgets('busca aceita dd/mm, dia, mês e dia da semana sem acento', (
    tester,
  ) async {
    client.daily = [
      _daily('D15', DateTime(2026, 12, 15)),
      _daily('D08', DateTime(2026, 12, 8)),
      _daily('D20', DateTime(2026, 11, 20)),
    ];
    await _openDialog(tester, container);

    Future<void> search(String query) async {
      await tester.enterText(
        find.descendant(of: _dialog(), matching: find.byType(TextField)),
        query,
      );
      await tester.pumpAndSettle();
    }

    await search('15/12');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsNothing);
    expect(find.text('Sexta, 20'), findsNothing);

    await search('15');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsNothing);

    await search('dezembro');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsOneWidget);
    expect(find.text('Sexta, 20'), findsNothing);

    await search('terca');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsOneWidget);
    expect(find.text('Sexta, 20'), findsNothing);

    await search('nada');
    expect(find.text('nenhum dia encontrado'), findsOneWidget);
  });

  testWidgets('busca casa mês/dia da semana pelo prefixo e número exato', (
    tester,
  ) async {
    client.daily = [
      _daily('D15', DateTime(2026, 12, 15)),
      _daily('D08', DateTime(2026, 12, 8)),
      _daily('D20', DateTime(2026, 11, 20)),
      _daily('D01', DateTime(2026, 1, 1)),
      _daily('D10', DateTime(2026, 1, 10)),
      _daily('D19', DateTime(2026, 1, 19)),
    ];
    await _openDialog(tester, container);

    Future<void> search(String query) async {
      await tester.enterText(
        find.descendant(of: _dialog(), matching: find.byType(TextField)),
        query,
      );
      await tester.pumpAndSettle();
    }

    await search('nov');
    expect(find.text('Sexta, 20'), findsOneWidget);
    expect(find.text('Terça, 15'), findsNothing);

    await search('ter');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsOneWidget);
    expect(find.text('Quinta, 1'), findsNothing);

    await search('15');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Terça, 8'), findsNothing);

    await search('15/12');
    expect(find.text('Terça, 15'), findsOneWidget);
    expect(find.text('Sexta, 20'), findsNothing);

    await search('1');
    expect(find.text('Quinta, 1'), findsOneWidget);
    expect(find.text('Sábado, 10'), findsNothing);
    expect(find.text('Segunda, 19'), findsNothing);
  });

  testWidgets('Hoje e Ontem seguem a virada e o ponto só aparece em Hoje', (
    tester,
  ) async {
    final today = currentDailyDate(DateTime.now(), '04:00');
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final older = DateTime(today.year, today.month, today.day - 2);
    client.daily = [
      _daily('T', today, unread: true),
      _daily('Y', yesterday, unread: true),
      _daily('O', older, unread: true),
    ];
    await _openDialog(tester, container);

    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Ontem'), findsOneWidget);
    expect(
      find.descendant(
        of: _dialog(),
        matching: find.byIcon(Icons.circle),
      ),
      findsOneWidget,
    );

    Future<void> search(String query) async {
      await tester.enterText(
        find.descendant(of: _dialog(), matching: find.byType(TextField)),
        query,
      );
      await tester.pumpAndSettle();
    }

    await search('hoj');
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Ontem'), findsNothing);

    await search('ont');
    expect(find.text('Hoje'), findsNothing);
    expect(find.text('Ontem'), findsOneWidget);
  });

  testWidgets('barra mostra ponto só no dia de hoje; normal não muda', (
    tester,
  ) async {
    final today = currentDailyDate(DateTime.now(), '04:00');
    final older = DateTime(today.year, today.month, today.day - 1);
    client.daily = [
      _daily('T', today, unread: true),
      _daily('Y', older, unread: true),
    ];
    client.chat = [
      const AgentSession(id: 'C1', title: 'conversa normal', unread: true),
    ];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: BmoTheme.themeData,
          home: const Scaffold(body: AgentSessionList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNWidgets(2));
    final yesterdayRow = find.ancestor(
      of: find.text('título Y'),
      matching: find.byType(Row),
    ).first;
    expect(
      find.descendant(of: yesterdayRow, matching: find.byIcon(Icons.circle)),
      findsNothing,
    );
  });

  testWidgets('tocar no dia escolhe a conversa e fecha a janela', (
    tester,
  ) async {
    client.daily = [
      _daily('A', DateTime(2026, 12, 15)),
      _daily('B', DateTime(2026, 12, 14)),
      _daily('C', DateTime(2026, 12, 13)),
      _daily('D', DateTime(2026, 12, 12)),
    ];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: BmoTheme.themeData,
          home: const Scaffold(body: AgentSessionList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Segunda, 14'));
    await tester.pumpAndSettle();

    expect(find.text('Conversas dos dias'), findsNothing);
    expect(container.read(selectedAgentSessionProvider(null)), 'B');
  });

  testWidgets('fechar e Esc fecham a janela; selecionado fica destacado', (
    tester,
  ) async {
    client.daily = [
      _daily('A', DateTime(2026, 12, 15)),
      _daily('B', DateTime(2026, 12, 14)),
    ];
    await _openDialog(tester, container, selectedId: 'B');

    final selectedText = tester.widget<Text>(find.text('Segunda, 14'));
    expect(selectedText.style?.color, BmoColors.accentGreen);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Conversas dos dias'), findsNothing);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Conversas dos dias'), findsNothing);
  });

  testWidgets('carregando, vazio e erro com Tentar de novo', (tester) async {
    client.dailyGate = Completer<List<AgentSession>>();
    await tester.pumpWidget(_dialogHost(container));
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    client.dailyGate!.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('nenhum dia ainda'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    client.dailyGate = null;
    client.failDaily = true;
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('não consegui carregar os dias'), findsOneWidget);

    client.failDaily = false;
    client.daily = [_daily('A', DateTime(2026, 12, 15))];
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Terça, 15'), findsOneWidget);
  });

  testWidgets('mobile é tela cheia; desktop limitado a 560 e 80% da altura', (
    tester,
  ) async {
    client.daily = [
      for (var day = 1; day <= 30; day++) _daily('D$day', DateTime(2026, 12, day)),
    ];

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);

    await _openDialog(tester, container);
    final desktopSize = tester.getSize(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    );
    expect(desktopSize.width, lessThanOrEqualTo(560));
    expect(desktopSize.height, lessThanOrEqualTo(600 * 0.8));

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final mobileSize = tester.getSize(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    );
    expect(mobileSize.width, 390);
    expect(mobileSize.height, 844);
  });
}
