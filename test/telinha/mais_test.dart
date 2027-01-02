import 'package:bmo_app/features/cadernos/data/caderno_providers.dart';
import 'package:bmo_app/features/telinha/widgets/pixel_mais.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um botão que abre o Mais e guarda para onde ele mandou ir.
Future<List<String>> _monta(WidgetTester tester, Size tamanho, {int prontas = 0}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final rotas = <String>[];
  await tester.pumpWidget(ProviderScope(
    overrides: [ideiasProntasProvider.overrideWithValue(prontas)],
    child: MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => abrirMais(context, rotas.add),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return rotas;
}

void main() {
  testWidgets('iPhone: o Mais sobe de baixo com Galeria e Caderno', (tester) async {
    final rotas = await _monta(tester, const Size(390, 844));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Galeria'), findsOneWidget);
    expect(find.text('Caderno'), findsOneWidget);
    await tester.tap(find.text('Caderno'));
    await tester.pumpAndSettle();
    expect(rotas, ['/caderno']);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('computador: o Mais abre no meio da tela e leva à Galeria', (tester) async {
    final rotas = await _monta(tester, const Size(1440, 900));
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Galeria'));
    await tester.pumpAndSettle();
    expect(rotas, ['/galeria']);
  });

  testWidgets('ideias prontas aparecem no Caderno', (tester) async {
    await _monta(tester, const Size(390, 844), prontas: 3);
    expect(find.text('3'), findsOneWidget);
    expect(find.bySemanticsLabel('Caderno, 3 novas'), findsOneWidget);
  });

  testWidgets('fechar sem escolher não leva a lugar nenhum', (tester) async {
    final rotas = await _monta(tester, const Size(1440, 900));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(rotas, isEmpty);
  });

  test('Galeria e Caderno acendem a tecla Mais', () {
    expect(rotaDoMais('/galeria'), isTrue);
    expect(rotaDoMais('/caderno'), isTrue);
    expect(rotaDoMais('/noticias'), isFalse);
    expect(rotaDoMais('/'), isFalse);
  });
}
