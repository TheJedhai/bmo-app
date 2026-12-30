import 'package:bmo_app/core/identity/identity_state.dart';
import 'package:bmo_app/features/missions/data/missions_providers.dart';
import 'package:bmo_app/features/missions/data/models/task.dart';
import 'package:bmo_app/features/telinha/telinha_data.dart';
import 'package:bmo_app/features/telinha/telinha_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final _agora = DateTime(2026, 12, 30, 11, 15);

Task _t(
  int id,
  String titulo, {
  DateTime? vence,
  String? hora,
  int ordem = 0,
  TaskStatus status = TaskStatus.pending,
  DateTime? feitaEm,
}) =>
    Task(
      id: id,
      title: titulo,
      dueDate: vence,
      dueTime: hora,
      folderId: 1,
      status: status,
      priority: 0,
      sortOrder: ordem,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
      completedAt: feitaEm,
    );

List<String> _titulos(List<Task> ts) => [for (final t in ts) t.title];

void main() {
  group('missoesDaHome', () {
    test('atrasadas primeiro, depois as de hoje, depois as sem data', () {
      final ordem = missoesDaHome([
        _t(1, 'anunciar bike'),
        _t(2, 'Pagar INSS', vence: DateTime(2026, 12, 29)),
        _t(3, 'Ligar pro banco', vence: DateTime(2026, 12, 30)),
      ], agora: _agora);
      expect(_titulos(ordem), ['Pagar INSS', 'Ligar pro banco', 'anunciar bike']);
    });

    test('sem data só entra se sobrar lugar', () {
      final ordem = missoesDaHome([
        _t(1, 'sem data 1'),
        _t(2, 'sem data 2'),
        _t(3, 'hoje 1', vence: DateTime(2026, 12, 30)),
        _t(4, 'atrasada 1', vence: DateTime(2026, 12, 20)),
        _t(5, 'hoje 2', vence: DateTime(2026, 12, 30)),
      ], agora: _agora);
      expect(_titulos(ordem), ['atrasada 1', 'hoje 1', 'hoje 2', 'sem data 1']);
    });

    test('a atrasada mais antiga vem antes, e as de hoje seguem o horário', () {
      final ordem = missoesDaHome([
        _t(1, 'hoje sem hora', vence: DateTime(2026, 12, 30)),
        _t(2, 'hoje 18h', vence: DateTime(2026, 12, 30), hora: '18:00:00'),
        _t(3, 'atrasada ontem', vence: DateTime(2026, 12, 29)),
        _t(4, 'hoje 9h', vence: DateTime(2026, 12, 30), hora: '09:00:00'),
        _t(5, 'atrasada semana passada', vence: DateTime(2026, 12, 22)),
      ], agora: _agora, limite: 10);
      expect(_titulos(ordem), [
        'atrasada semana passada',
        'atrasada ontem',
        'hoje 9h',
        'hoje 18h',
        'hoje sem hora',
      ]);
    });

    test('feitas somem, e o que só vence depois de hoje fica de fora', () {
      final ordem = missoesDaHome([
        _t(1, 'Pagar conta de água',
            vence: DateTime(2026, 12, 30),
            status: TaskStatus.done,
            feitaEm: DateTime(2026, 12, 30, 9)),
        _t(2, 'Pagar INSS', vence: DateTime(2026, 12, 29)),
        _t(3, 'Regar plantas', vence: DateTime(2026, 12, 31)),
      ], agora: _agora);
      expect(_titulos(ordem), ['Pagar INSS']);
    });

    test('sem data seguem a ordem da lista de Missões', () {
      final ordem = missoesDaHome([
        _t(1, 'segunda', ordem: 2),
        _t(2, 'primeira', ordem: 1),
      ], agora: _agora);
      expect(_titulos(ordem), ['primeira', 'segunda']);
    });
  });

  group('coluna Missões da Home', () {
    setUpAll(() => initializeDateFormatting('pt_BR'));

    testWidgets('mostra atrasada antes da sem data e esconde a feita', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // A letra dos testes (Ahem) é maior que a do app: as teclas estouram
      // alguns pixels aqui, coisa que não acontece no app.
      final antigo = FlutterError.onError;
      FlutterError.onError = (d) {
        if (d.exceptionAsString().contains('overflowed')) return;
        antigo?.call(d);
      };
      addTearDown(() => FlutterError.onError = antigo);

      final ontem = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWith((ref) => null),
          dashboardMissionsProvider.overrideWithValue(AsyncData([
            _t(1, 'anunciar bike elétrica OLX'),
            _t(2, 'Pagar INSS', vence: DateTime(ontem.year, ontem.month, ontem.day)),
            _t(3, 'Pagar conta de água',
                status: TaskStatus.done, feitaEm: DateTime.now()),
          ])),
        ],
        child: const MaterialApp(home: TelinhaHomeScreen()),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final inss = find.text('Pagar INSS');
      final bike = find.text('anunciar bike elétrica OLX');
      expect(inss, findsOneWidget);
      expect(bike, findsOneWidget);
      expect(tester.getTopLeft(inss).dy, lessThan(tester.getTopLeft(bike).dy));
      expect(find.text('atrasada'), findsOneWidget);
      expect(find.text('Pagar conta de água'), findsNothing);
      expect(find.text('feita'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
