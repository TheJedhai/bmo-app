import 'package:bmo_app/features/telinha/pixel/face_scene.dart';
import 'package:bmo_app/features/telinha/pixel/jardim_vivo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('os quatro bichos têm desenho retangular em toda ação e direção', () {
    final jardim = JardimVivo.instancia;
    expect(jardim.bichos.map((b) => b.nome), ['Balder', 'Zuko', 'Bartolomeu', 'Nyako']);
    for (final b in jardim.bichos) {
      for (final acao in AcaoBicho.values) {
        for (final dir in const [1, -1]) {
          for (var passo = 0; passo < 8; passo++) {
            b
              ..acao = acao
              ..dir = dir
              ..passo = passo;
            final d = desenhoDo(b);
            expect(d, isNotEmpty);
            expect(d.map((l) => l.length).toSet().length, 1, reason: '${b.nome} $acao');
          }
        }
      }
    }
  });

  test('a cena larga cabe em qualquer largura e põe a casa no canto', () {
    for (final w in const [200, 300, 560]) {
      final l = LayoutCena.computadorPara(w);
      expect(l.w, w);
      expect(l.h, 76);
      expect(l.xCasa + 24, lessThanOrEqualTo(w));
      final cena = montarCena(layout: l, quadro: 3, feitas: const [true, false], bichos: JardimVivo.instancia.naCena(), soCasaENoticias: true);
      expect(cena.w, w);
    }
  });

  test('a faixa do topo monta com bichos e flores', () {
    final f = montarFaixa(w: 300, h: 39, quadro: 2, feitas: const [true, false, true], bichos: JardimVivo.instancia.naCena(), reservaDireita: 30);
    expect(f.h, 39);
  });
}
