// Um chip por ferramenta dentro da mesma resposta do BMO.
//
// Run:
//   flutter test test/agent_chat/agent_tool_chip_grouping_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bmo_app/features/agent_chat/data/agent_message.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_message_list.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_part_widgets.dart';

AgentToolPart _tool(
  String callId, {
  String name = 'web_search',
  String label = 'Pesquisar na web',
  AgentToolStatus status = AgentToolStatus.ok,
}) =>
    AgentToolPart(
      callId: callId,
      name: name,
      label: label,
      status: status,
    );

AgentMessage _assistant(String id, List<AgentPart> parts) => AgentMessage(
      id: id,
      role: AgentRole.assistant,
      parts: parts,
    );

Future<void> _pump(WidgetTester tester, List<AgentMessage> messages) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: AgentMessageList(
        messages: messages,
        onApprove: (_) {},
        onDeny: (_, _) {},
      ),
    ),
  ));
}

List<AgentToolChip> _chips(WidgetTester tester) =>
    tester.widgetList<AgentToolChip>(find.byType(AgentToolChip)).toList();

void main() {
  testWidgets('4 buscas viram 1 chip', (tester) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1'),
        _tool('c2'),
        _tool('c3'),
        _tool('c4'),
      ]),
    ]);

    expect(find.byType(AgentToolChip), findsOneWidget);
    expect(find.text('Pesquisar na web'), findsOneWidget);
  });

  testWidgets('buscas intercaladas com texto e raciocínio viram 1 chip', (
    tester,
  ) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1'),
        const AgentTextPart('vou pesquisar'),
        const AgentReasoningPart('preciso checar dois pontos'),
        _tool('c2'),
        const AgentTextPart('mais uma busca'),
        _tool('c3'),
        const AgentReasoningPart('agora sim'),
        _tool('c4'),
      ]),
    ]);

    expect(find.byType(AgentToolChip), findsOneWidget);
  });

  testWidgets('duas ferramentas diferentes viram 2 chips', (tester) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1', name: 'web_search', label: 'Pesquisar na web'),
        _tool('c2', name: 'fetch_page', label: 'Abrir página'),
        _tool('c3', name: 'web_search', label: 'Pesquisar na web'),
      ]),
    ]);

    final chips = _chips(tester);
    expect(chips, hasLength(2));
    expect(chips.map((c) => c.part.name), ['web_search', 'fetch_page']);
  });

  testWidgets('rodando + certo fica rodando', (tester) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1', status: AgentToolStatus.ok),
        _tool('c2', status: AgentToolStatus.running),
      ]),
    ]);

    expect(_chips(tester).single.part.status, AgentToolStatus.running);
  });

  testWidgets('falhou + certo fica certo', (tester) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1', status: AgentToolStatus.failed),
        _tool('c2', status: AgentToolStatus.ok),
      ]),
    ]);

    expect(_chips(tester).single.part.status, AgentToolStatus.ok);
  });

  testWidgets('dois envios com aprovação continuam 2 chips', (tester) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1', name: 'delete_task', label: 'Apagar tarefa'),
        const AgentApprovalPart(
          callId: 'c1',
          tool: 'delete_task',
          label: 'Apagar tarefa',
          summary: 'Apagar a tarefa 1',
          decision: AgentApprovalDecision.approved,
        ),
        _tool('c2', name: 'delete_task', label: 'Apagar tarefa'),
        const AgentApprovalPart(
          callId: 'c2',
          tool: 'delete_task',
          label: 'Apagar tarefa',
          summary: 'Apagar a tarefa 2',
          decision: AgentApprovalDecision.approved,
        ),
      ]),
    ]);

    expect(find.byType(AgentToolChip), findsNWidgets(2));
  });

  testWidgets('mensagens assistentes seguidas do mesmo turno agrupam', (
    tester,
  ) async {
    await _pump(tester, [
      _assistant('m1', [
        _tool('c1', status: AgentToolStatus.ok),
        _tool('c2', status: AgentToolStatus.failed),
      ]),
      _assistant('m2', [
        const AgentTextPart('resultado'),
        _tool('c3', status: AgentToolStatus.ok),
      ]),
    ]);

    expect(find.byType(AgentToolChip), findsOneWidget);
    expect(_chips(tester).single.part.status, AgentToolStatus.ok);
    expect(find.text('resultado'), findsOneWidget);
  });
}
