import 'package:bmo_app/features/telinha/pixel/face_scene.dart';
import 'package:bmo_app/features/telinha/pixel/jardim_vivo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('os quatro bichos têm desenho retangular em toda ação e direção', () {
    final jardim = JardimVivo.instancia;
    expect(jardim.bichos.map((b) => b.nome), ['Balder', 'Zuko', 'Bartolomeu', 'Nyako']);
    for (final b in jardim.bichos) {
      final largura = larguraDo(b);
      for (final acao in AcaoBicho.values) {
        for (final dir in const [1, -1]) {
          for (var passo = 0; passo < 8; passo++) {
            b
              ..acao = acao
              ..dir = dir
              ..passo = passo
              ..idade = passo * 7;
            final d = desenhoDo(b, celula: passo);
            expect(d, isNotEmpty);
            expect(d.map((l) => l.length).toSet(), {largura}, reason: '${b.nome} $acao');
          }
        }
      }
    }
  });

  test('andando, o quadro muda a cada célula e repete a cada 4', () {
    final b = JardimVivo.instancia.bichos.first
      ..acao = AcaoBicho.andando
      ..dir = 1;
    final quadros = [for (var c = 0; c < 8; c++) quadroDo(b, celula: c)];
    expect(quadros.sublist(0, 4).toSet().length, 4);
    expect(quadros.sublist(4), quadros.sublist(0, 4));
  });

  test('o jardim vive sem quebrar por muito tempo', () {
    final jardim = JardimVivo.instancia;
    final vistas = <AcaoBicho>{};
    for (var i = 0; i < 3000; i++) {
      jardim.avancar(1);
      for (final b in jardim.bichos) {
        expect(b.x, inInclusiveRange(JardimVivo.minX, JardimVivo.maxX));
        desenhoDo(b, celula: i);
        vistas.add(b.acao);
      }
    }
    // Em 5 minutos de jardim aparecem andar, cheirar e lamber.
    expect(vistas, containsAll([AcaoBicho.andando, AcaoBicho.cheirando, AcaoBicho.lambendo, AcaoBicho.frente]));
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

  test('sol no meio ao meio-dia, lua no meio à meia-noite', () {
    final meioDia = astroDoCeu(DateTime(2026, 12, 28, 12));
    expect(meioDia.sol, isTrue);
    expect(meioDia.t, closeTo(.5, 1e-9));
    final meiaNoite = astroDoCeu(DateTime(2026, 12, 29));
    expect(meiaNoite.sol, isFalse);
    expect(meiaNoite.t, closeTo(.5, 1e-9));
    expect(astroDoCeu(DateTime(2026, 12, 28, 7)).t, lessThan(.2));
    expect(astroDoCeu(DateTime(2026, 12, 28, 17)).t, greaterThan(.8));
  });
}
