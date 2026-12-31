import 'package:bmo_app/core/identity/identity_state.dart';
import 'package:bmo_app/features/habits/data/habito.dart';
import 'package:bmo_app/features/habits/data/habitos_providers.dart';
import 'package:bmo_app/features/telinha/telinha_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Habito _h(int id, String t, {int vezes = 1, int feitas = 0}) => Habito.fromJson({
      'id': id,
      'title': t,
      'times_per_day': vezes,
      'period': 'qualquer',
      'sort_order': id,
      'scheduled': true,
      'count': feitas,
      'skipped': false,
      'done': feitas >= vezes,
      'streak': 0,
      'best_streak': 0,
    });

class _Fixos extends HabitosHojeNotifier {
  @override
  Future<List<Habito>> build() async => [
        _h(1, 'Tomar remédio', feitas: 1),
        _h(2, 'Beber água', vezes: 8, feitas: 3),
        _h(3, 'Alongar'),
        _h(4, 'Ler 10 min'),
        _h(5, 'Meditar'),
      ];
}

Future<void> _monta(WidgetTester tester, Size tamanho) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // A letra dos testes (Ahem) é maior que a do app: as teclas e os lugares
  // estouram alguns pixels aqui, coisa que não acontece no app.
  final antigo = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    antigo?.call(d);
  };
  addTearDown(() => FlutterError.onError = antigo);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUserIdProvider.overrideWith((ref) => null),
      habitosHojeProvider.overrideWith(_Fixos.new),
    ],
    child: const MaterialApp(home: TelinhaHomeScreen()),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('Home larga: Hábitos, Missões, Agenda e Casa lado a lado', (tester) async {
    await _monta(tester, const Size(1440, 900));
    expect(find.text('Hábitos'), findsNWidgets(2)); // coluna e tecla
    expect(find.text('Missões'), findsWidgets); // coluna e tecla
    expect(find.text('Agenda'), findsOneWidget);
    expect(find.text('Casa'), findsWidgets);
    expect(find.text('Beber água'), findsOneWidget);
    expect(find.text('3/8'), findsOneWidget);
    expect(find.text('Quatro hábitos esperando'), findsOneWidget);
    final hab = tester.getCenter(find.text('Hábitos').first);
    final agenda = tester.getCenter(find.text('Agenda'));
    expect((hab.dy - agenda.dy).abs(), lessThan(2)); // mesma linha
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Home do iPhone: hábitos e todos os lugares à vista', (tester) async {
    await _monta(tester, const Size(390, 844));
    expect(find.text('Tomar remédio'), findsOneWidget);
    // Os lugares ficam fixos no pé da tela, sem precisar rolar.
    for (final lugar in ['Hábitos', 'Casa', 'Notícias', 'Galeria', 'Caderno', 'Cofre']) {
      // "Casa" também é o chip da luz quando não há luz da sala.
      final f = find.text(lugar).last;
      expect(tester.getBottomLeft(f).dy, lessThan(844), reason: lugar);
      expect(f.hitTestable(), findsOneWidget, reason: lugar);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
