import 'package:bmo_app/features/habits/data/habito.dart';
import 'package:bmo_app/features/habits/data/habitos_providers.dart';
import 'package:bmo_app/features/telinha/pixel/face_scene.dart';
import 'package:bmo_app/features/telinha/telas/pixel_habitos_screen.dart';
import 'package:bmo_app/features/telinha/telinha_data.dart';
import 'package:bmo_app/features/telinha/telinha_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Habito _h(int id, String t, {int vezes = 1, int feitas = 0, bool pulado = false, bool vale = true, String periodo = 'qualquer'}) =>
    Habito.fromJson({
      'id': id,
      'title': t,
      'times_per_day': vezes,
      'days': null,
      'period': periodo,
      'reminder_times': null,
      'sort_order': id,
      'scheduled': vale,
      'count': feitas,
      'skipped': pulado,
      'done': feitas >= vezes,
      'streak': 3,
      'best_streak': 5,
    });

class _Fixos extends HabitosHojeNotifier {
  _Fixos(this.lista);
  final List<Habito> lista;
  @override
  Future<List<Habito>> build() async => lista;
}

void main() {
  test('estado da flor: broto, meio aberta e aberta', () {
    expect(_h(1, 'Água', vezes: 8).flor, EstadoFlor.broto);
    expect(_h(1, 'Água', vezes: 8, feitas: 3).flor, EstadoFlor.meio);
    expect(_h(1, 'Água', vezes: 8, feitas: 8).flor, EstadoFlor.aberta);
    expect(_h(1, 'Água', vezes: 8, feitas: 3).falta, 5);
    expect(_h(1, 'Água', vezes: 8, feitas: 3).comContagem(9).done, isTrue);
  });

  test('jardim: 4 primeiros viram flor e o sorriso segue o dia', () {
    final j = JardimDoDia(
      habitos: [_h(1, 'A'), _h(2, 'B', vezes: 4, feitas: 2), _h(3, 'C', feitas: 1), _h(4, 'D'), _h(5, 'E')],
      progresso: .3,
    );
    expect(j.feitas, [false, false, true, false]);
    expect(j.meias, [false, true, false, false]);
    expect(j.abertas, closeTo(1.2, 1e-9));
  });

  test('fala do rosto', () {
    String f(List<Habito> h) => falaDoJardim(JardimDoDia(habitos: h, progresso: 0));
    expect(f([]), 'Nenhum hábito para hoje');
    expect(f([_h(1, 'A', feitas: 1)]), 'Jardim todo aberto hoje!');
    expect(f([_h(1, 'Água', vezes: 8, feitas: 3)]), 'Faltam 5 de Água');
    expect(f([_h(1, 'Ler'), _h(2, 'A', feitas: 1)]), 'Só falta Ler');
    expect(f([_h(1, 'A'), _h(2, 'B'), _h(3, 'C')]), 'Três flores esperando');
    expect(f([for (var i = 0; i < 6; i++) _h(i, 'H$i')]), 'Seis hábitos esperando');
    expect(f([_h(1, 'A'), _h(2, 'B', pulado: true)]), 'Só falta A');
  });

  test('cena com flor meio aberta monta nos dois tamanhos', () {
    for (final l in [LayoutCena.iphone, LayoutCena.computadorLargo]) {
      final g = montarCena(layout: l, quadro: 1, feitas: const [true, false, false], meias: const [false, true, false], abertas: 1.5);
      expect(g.w, l.w);
    }
    final faixa = montarFaixa(w: 200, h: 40, quadro: 1, feitas: const [false, true], meias: const [true, false], bichos: const []);
    expect(faixa.w, 200);
  });

  testWidgets('tela Hábitos mostra os grupos e abre o formulário', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lista = [
      _h(1, 'Tomar remédio', feitas: 1, periodo: 'manha'),
      _h(2, 'Beber água', vezes: 8, feitas: 3),
      _h(3, 'Ler 10 min', periodo: 'noite'),
      _h(4, 'Correr', vale: false),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        habitosHojeProvider.overrideWith(() => _Fixos(lista)),
        semanaHabitosProvider.overrideWith((ref) async => [
              for (var k = 6; k >= 0; k--)
                DiaHabitos(dia: DateTime.now().subtract(Duration(days: k)), valiam: 3, feitos: k % 3, progresso: (k % 3) / 2),
            ]),
      ],
      child: const MaterialApp(home: Scaffold(body: PixelHabitosScreen())),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('MANHÃ'), findsOneWidget);
    expect(find.text('QUALQUER HORA'), findsOneWidget);
    expect(find.text('NOITE'), findsOneWidget);
    expect(find.text('HOJE NÃO'), findsOneWidget);
    expect(find.text('3/8'), findsOneWidget);
    expect(find.text('2 de 3 feitos hoje'), findsNothing); // só um feito
    expect(find.text('1 de 3 feitos hoje'), findsOneWidget);
    await tester.tap(find.text('Novo hábito'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('VEZES POR DIA'), findsOneWidget);
    expect(find.text('Todo dia'), findsOneWidget);
  });
}
