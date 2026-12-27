import 'dart:convert';
import 'dart:io';

import 'package:bmo_app/features/telinha/pixel/face_scene.dart';
import 'package:bmo_app/features/telinha/pixel/pixel_grid.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compara a cena em Dart com a cena do desenho original (JavaScript do
/// quadro "App na telinha"). O JSON foi gerado rodando o próprio código do
/// desenho, com os mesmos quadros e estados.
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
      ),
    );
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
