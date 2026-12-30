import 'dart:convert';
import 'dart:io';

import 'package:bmo_app/features/telinha/pixel/face_scene.dart';
import 'package:bmo_app/features/telinha/pixel/pixel_grid.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trava a cena desenhada: compara com o JSON dos mesmos quadros e estados.
/// O JSON nasceu do desenho original (quadro "App na telinha") e foi
/// refeito em 30/12/2026 com o rosto novo (olhos retângulo, boquinha) e a
/// linha clara do chão, aprovados em 28/12. O sol e a lua ficam de fora
/// (`comAstro: false`) porque dependem da hora; o teste próprio deles fixa
/// a hora.
void main() {
  final golden = jsonDecode(
    File('test/telinha/face_scene_golden.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  List<String> linhas(PixelGrid g) => [
        for (var y = 0; y < g.h; y++)
          [for (var x = 0; x < g.w; x++) g.at(x, y) ?? '.'].join(),
      ];

  void confere(String caso, PixelGrid g) {
    final esperado = (golden[caso] as List).cast<String>();
    final obtido = linhas(g);
    expect(obtido.length, esperado.length, reason: caso);
    for (var y = 0; y < esperado.length; y++) {
      expect(obtido[y], esperado[y], reason: '$caso, linha $y');
    }
  }

  test('iPhone, quadro 5, duas flores abertas', () {
    confere(
      'iphone_f5',
      montarCena(
        layout: LayoutCena.iphone,
        quadro: 5,
        feitas: const [true, false, true, false],
        comAstro: false,
      ),
    );
  });

  test('iPhone, flor do 2º canteiro abrindo', () {
    confere(
      'iphone_pop',
      montarCena(
        layout: LayoutCena.iphone,
        quadro: 9,
        feitas: const [true, true, true, false],
        abrindo: const FlorAbrindo(1, 4),
        comAstro: false,
      ),
    );
  });

  test('computador, quadro 5, sala acesa', () {
    confere(
      'computador_f5',
      montarCena(
        layout: LayoutCena.computadorLargo,
        quadro: 5,
        feitas: const [true, false, true, false],
        comAstro: false,
      ),
    );
  });

  test('sol e lua entram por cima do desenho, conforme a hora', () {
    PixelGrid cena({DateTime? agora, bool comAstro = true}) => montarCena(
          layout: LayoutCena.iphone,
          quadro: 5,
          feitas: const [true, false, true, false],
          agora: agora,
          comAstro: comAstro,
        );
    final semAstro = linhas(cena(comAstro: false));
    final meioDia = linhas(cena(agora: DateTime(2026, 12, 30, 12)));
    final meiaNoite = linhas(cena(agora: DateTime(2026, 12, 30, 0)));
    expect(meioDia, isNot(semAstro));
    expect(meiaNoite, isNot(semAstro));
    expect(meioDia, isNot(meiaNoite));
    // A mesma hora dá sempre a mesma cena.
    expect(linhas(cena(agora: DateTime(2026, 12, 30, 12))), meioDia);
  });

  test('jardim com menos de 4 missões não quebra', () {
    for (var n = 0; n <= 4; n++) {
      final g = montarCena(
        layout: LayoutCena.iphone,
        quadro: 0,
        feitas: List.filled(n, false),
      );
      expect(g.w, 90);
    }
  });
}
