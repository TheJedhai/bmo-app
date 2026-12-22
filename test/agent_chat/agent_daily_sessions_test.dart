// Conversa do dia (etapa 9): seção "Dias" separada das conversas normais e
// abertura padrão na conversa do dia mais recente.
//
// Run:
//   flutter test test/agent_chat/agent_daily_sessions_test.dart

import 'dart:async';

import 'package:flutter/material.dart';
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
import 'package:bmo_app/features/agent_chat/widgets/agent_chat_screen.dart';

class FakeDailyClient extends AgentChatClient {
  FakeDailyClient() : super(client: http.Client(), baseUrl: 'http://fake');

  /// A conversa do dia de hoje, devolvida pelo `POST /sessions/daily`.
  final today = AgentSession.fromJson({
    'id': 'TODAY',
    'title': 'hoje',
    'kind': 'daily',
    'day': DateTime.now().toIso8601String().substring(0, 10),
    'unread': true,
  });

  final daily = [
    AgentSession.fromJson({
      'id': 'D1',
      'title': '17/11/2026',
      'kind': 'daily',
      'day': '2026-11-17',
    }),
  ];

  /// Dias antigos extras, para a barra e a janela "Ver mais".
  List<AgentSession> extraDaily = const [];

  final readCalls = <String>[];
  final listedKinds = <String>[];
  int ensureCalls = 0;
  int? lastProjectId;

  @override
  Future<AgentSession> ensureDailySession() async {
    ensureCalls++;
    return today;
  }

  @override
  Future<List<AgentSession>> listSessions({
    int? projectId,
    String kind = 'chat',
  }) async {
    listedKinds.add(kind);
    lastProjectId = projectId;
    if (kind == 'daily') return [today, ...daily, ...extraDaily];
    return [
      AgentSession.fromJson({'id': 'C1', 'title': 'conversa normal'}),
    ];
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

Widget _screen(ProviderContainer container, {int? projectId}) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: BmoTheme.themeData,
        home: AgentChatScreen(projectId: projectId),
      ),
    );

void main() {
  late FakeDailyClient client;
  late StreamController<Map<String, dynamic>> events;
  late ProviderContainer container;

  setUp(() {
    client = FakeDailyClient();
    events = StreamController<Map<String, dynamic>>.broadcast();
    container = ProviderContainer(
      overrides: [
        agentChatClientProvider.overrideWithValue(client),
        agentChatPollIntervalProvider.overrideWithValue(Duration.zero),
        eventsStreamProvider.overrideWith((ref) => events.stream),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await events.close();
    });
    container.read(currentUserIdProvider.notifier).state = 1;
  });

  testWidgets(
    'chat principal abre na conversa do dia via POST /sessions/daily',
    (tester) async {
      await tester.pumpWidget(_screen(container));
      await tester.pumpAndSettle();

      expect(client.ensureCalls, 1);
      expect(client.listedKinds, contains('daily'));
      expect(
        container.read(selectedAgentSessionProvider(null)),
        'TODAY',
        reason: 'a sessão devolvida pelo ensure é a de hoje',
      );
      expect(client.readCalls, contains('TODAY'));
    },
  );

  testWidgets('seção Dias lista as datas antes das conversas normais', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(container));
    await tester.pumpAndSettle();

    expect(find.text('Dias'), findsOneWidget);
    expect(find.text('Conversas'), findsOneWidget);
    expect(find.text('hoje'), findsOneWidget);
    expect(find.text('17/11/2026'), findsOneWidget);
    expect(find.text('conversa normal'), findsOneWidget);

    final daysY = tester.getTopLeft(find.text('Dias')).dy;
    final normalY = tester.getTopLeft(find.text('conversa normal')).dy;
    expect(daysY, lessThan(normalY));
  });

  testWidgets('só 3 dias na barra; o selecionado antigo fica e "Ver mais" '
      'abre a janela', (tester) async {
    AgentSession aged(String id, String title, String day) =>
        AgentSession.fromJson({
          'id': id,
          'title': title,
          'kind': 'daily',
          'day': day,
        });
    client.extraDaily = [
      aged('D2', '16/11/2026', '2026-11-16'),
      aged('D3', '15/11/2026', '2026-11-15'),
      aged('D4', '14/11/2026', '2026-11-14'),
      aged('D5', '13/11/2026', '2026-11-13'),
    ];
    // Conversa antiga aberta: continua visível mesmo recolhida.
    container.read(selectedAgentSessionProvider(null).notifier).select('D5');

    await tester.pumpWidget(_screen(container));
    await tester.pumpAndSettle();

    expect(find.text('hoje'), findsOneWidget);
    expect(find.text('17/11/2026'), findsOneWidget);
    expect(find.text('16/11/2026'), findsOneWidget);
    expect(find.text('15/11/2026'), findsNothing);
    expect(find.text('13/11/2026'), findsOneWidget);
    expect(find.text('Mais dias (2)'), findsNothing);
    expect(find.text('Ver mais'), findsOneWidget);

    await tester.tap(find.text('Ver mais'));
    await tester.pumpAndSettle();

    expect(find.text('Conversas dos dias'), findsOneWidget);
    expect(find.text('Novembro de 2026'), findsOneWidget);
    expect(find.text('Terça, 17'), findsOneWidget);
    expect(find.text('Domingo, 15'), findsOneWidget);
    expect(find.text('Sábado, 14'), findsOneWidget);
    expect(find.text('Sexta, 13'), findsOneWidget);
  });

  testWidgets('chat de projeto não abre conversa do dia', (tester) async {
    await tester.pumpWidget(_screen(container, projectId: 7));
    await tester.pumpAndSettle();

    expect(client.lastProjectId, 7);
    expect(client.listedKinds, isNot(contains('daily')));
    expect(container.read(selectedAgentSessionProvider(7)), isNull);
    expect(find.text('Dias'), findsNothing);
  });
}
