import 'dart:math' as math;

import '../telinha_colors.dart';
import 'jardim_vivo.dart';
import 'rosto.dart';
import 'pixel_grid.dart';
import 'sprites.dart';

/// O que o BMO está fazendo com a voz agora.
enum VozEstado { quieto, ouvindo, falando }

/// Uma flor que acabou de abrir: qual canteiro e em que quadro.
class FlorAbrindo {
  const FlorAbrindo(this.canteiro, this.quadro);
  final int canteiro;
  final int quadro;
}

/// Medidas de cada versão da cena (iPhone e computador), tiradas do quadro.
class LayoutCena {
  const LayoutCena({
    required this.w,
    required this.h,
    required this.olhosX,
    required this.olhoY,
    required this.olhoRx,
    required this.olhoRy,
    required this.bochechas,
    required this.plantasX,
    required this.bichosX,
    required this.estrelas,
    required this.chaoAltura,
    required this.chaoPorFlor,
    required this.ondaDivisor,
    this.computador = false,
    this.xNoticias = 186,
    this.xCasa = 203,
    this.xAstro = 192,
    this.minis = const [[4, 0], [30, 2], [57, 3], [84, 1], [116, 0], [120, 2], [146, 1], [158, 3], [168, 0]],
    this.nuvens = const [[20, 6], [120, 2], [168, 4]],
  });

  /// Cena do computador com a largura que a tela tiver, para o céu caber
  /// inteiro em qualquer proporção (tela cheia larga ou janela estreita).
  /// [w] é a largura em pixels de pixel-art; a altura fica sempre 76.
  factory LayoutCena.computadorPara(int w) {
    w = math.max(200, w);
    final c = w ~/ 2;
    double p(num x) => x * w / 230;
    return LayoutCena(
      w: w,
      h: 76,
      olhosX: [c - 22, c + 22],
      olhoY: 21,
      olhoRx: 8,
      olhoRy: 10,
      bochechas: [[c - 40, 32], [c + 33, 32]],
      plantasX: [p(38).round(), c - 23, c + 11, math.min(p(176).round(), w - 54)],
      bichosX: const [45, 101, 133],
      estrelas: [for (final e in computadorLargo.estrelas) [p(e[0]).round(), e[1]]],
      chaoAltura: 6,
      chaoPorFlor: 2,
      ondaDivisor: 7,
      computador: true,
      xNoticias: w - 44,
      xCasa: w - 27,
      xAstro: w - 38,
      minis: [
        for (final m in const [[4, 0], [30, 2], [57, 3], [84, 1], [116, 0], [120, 2], [146, 1], [158, 3], [168, 0]])
          if (p(m[0]) < w - 48) [p(m[0]).round(), m[1]],
      ],
      nuvens: [[p(20).round(), 6], [p(120).round(), 2], [p(168).round(), 4]],
    );
  }

  final int w;
  final int h;
  final List<int> olhosX;
  final int olhoY;
  final int olhoRx;
  final int olhoRy;
  final List<List<int>> bochechas;
  final List<int> plantasX;
  final List<int> bichosX;
  final List<List<int>> estrelas;
  final double chaoAltura;
  final double chaoPorFlor;
  final double ondaDivisor;
  final bool computador;
  final int xNoticias;
  final int xCasa;
  final int xAstro;
  final List<List<int>> minis;
  final List<List<int>> nuvens;

  static const iphone = LayoutCena(
    w: 90,
    h: 74,
    olhosX: [27, 62],
    olhoY: 24,
    olhoRx: 7,
    olhoRy: 8,
    bochechas: [[13, 32], [70, 32]],
    plantasX: [8, 31, 58, 81],
    bichosX: [15, 39, 66],
    estrelas: [[8, 22], [44, 7], [73, 18], [84, 28], [5, 36], [66, 10], [44, 27], [51, 37]],
    chaoAltura: 6,
    chaoPorFlor: 2.2,
    ondaDivisor: 4.6,
  );

  static const computadorLargo = LayoutCena(
    w: 230,
    h: 76,
    olhosX: [93, 137],
    olhoY: 21,
    olhoRx: 8,
    olhoRy: 10,
    bochechas: [[75, 32], [148, 32]],
    plantasX: [38, 92, 126, 176],
    bichosX: [45, 101, 133],
    estrelas: [[8, 30], [22, 38], [44, 26], [73, 9], [60, 33], [66, 17], [78, 40], [112, 6], [118, 24], [150, 12], [160, 34], [172, 20], [186, 8], [200, 26], [214, 34], [52, 12], [140, 44]],
    chaoAltura: 6,
    chaoPorFlor: 2,
    ondaDivisor: 7,
    computador: true,
  );

  /// Lugares da Home no computador, só a casa e a caixa de correio, lado a
  /// lado (pedido do Jedhai em 28/12/2026). As outras telas ficam nas teclas.
  static const lugaresHome = <String, int>{
    'noticias': 186,
    'casa': 203,
  };

  /// Lugares do jardim no computador como no quadro: sprite e posição x.
  static const lugares = <String, int>{
    'noticias': 13,
    'galeria': 65,
    'coding': 150,
    'casa': 183,
    'cofre': 209,
  };
}

/// Monta um quadro da cena: céu, olhos, bochechas, chão-sorriso, bichos e
/// as flores dos hábitos de hoje.
///
/// [feitas] tem uma posição por canteiro (até 4); um canteiro sem hábito
/// fica sem planta. Mesma lógica do `cena()` do desenho.
PixelGrid montarCena({
  required LayoutCena layout,
  required int quadro,
  required List<bool> feitas,
  List<bool> meias = const [],
  double? abertas,
  FlorAbrindo? abrindo,
  VozEstado voz = VozEstado.quieto,
  bool semMovimento = false,
  bool salaAcesa = true,
  bool soCasaENoticias = false,
  bool cartaNova = true,
  MomentoDoCeu ceu = MomentoDoCeu.noite,
  List<BichoNaCena>? bichos,
  DateTime? agora,
  bool comAstro = true,
}) {
  final f = quadro;
  final buf = PixelGrid(layout.w, layout.h);
  // O sorriso do chão cresce com a parte do dia feita: [abertas] vai de 0 a
  // 4 (hábitos). Sem ele, conta as flores abertas, como antes.
  final n = abertas ?? feitas.where((x) => x).length.toDouble();
  final forca = voz == VozEstado.quieto || semMovimento
      ? 0.0
      : voz == VozEstado.falando
          ? 3.2 + 1.3 * math.sin(f * 1.1)
          : 1.2;
  final meio = (layout.w - 1) / 2;

  int chao(int x) {
    final u = (x - meio) / meio;
    final v = math.max(0.0, 1 - u * u);
    return (50 +
            (layout.chaoAltura + n * layout.chaoPorFlor) * v +
            forca * math.sqrt(v) * math.sin(x / layout.ondaDivisor - f * .9))
        .round();
  }

  // Estrelas piscando (de noite todas; no amanhecer e no fim da tarde, poucas).
  if (ceu != MomentoDoCeu.dia) {
    for (var k = 0; k < layout.estrelas.length; k++) {
      if (ceu != MomentoDoCeu.noite && k % 3 != 0) continue;
      final e = layout.estrelas[k];
      if ((f + k * 5) % 22 > 2) buf.set(e[0], e[1], k % 3 != 0 ? 'm' : 'y');
    }
  }

  // Nuvens passando devagar durante o dia.
  if (ceu == MomentoDoCeu.dia) {
    final passo = semMovimento ? 0 : f ~/ 8;
    final nuvens = layout.computador ? layout.nuvens : const [[6, 6], [60, 3]];
    for (final n in nuvens) {
      final x = (n[0] + passo) % (layout.w + 12) - 10;
      buf.stamp(kNuvem, x, n[1]);
    }
  }

  // Sol de dia e lua de noite andando num arco pelo céu, conforme a hora:
  // nascem à esquerda (6h / 18h), ficam no alto do meio ao meio-dia e à
  // meia-noite, e se põem à direita. Ficam atrás do chão, dos olhos e da casa.
  // Sem astro ([comAstro] falso) a cena fica igual à do desenho original.
  if (comAstro) {
    carimbarAstro(buf, agora ?? DateTime.now(),
        xMin: 14, xMax: layout.w - 14, yTopo: 2, yBaixo: layout.computador ? 36 : 30);
  }

  // Chão: a linha clara é o sorriso.
  for (var x = 0; x < layout.w; x++) {
    final g = chao(x);
    final fim = [
      g + 2,
      chao(math.max(0, x - 1)),
      chao(math.min(layout.w - 1, x + 1)),
    ].reduce(math.max);
    for (var y = g; y < layout.h; y++) {
      buf.set(x, y, y < fim ? 'L' : 'n');
    }
  }

  final idade = abrindo == null ? 99 : f - abrindo.quadro;
  final alegre = idade < 12;
  final modo = alegre || (voz == VozEstado.falando && f % 14 > 9)
      ? _Olho.feliz
      : (f % 34 < 1 && f > 3 ? _Olho.piscando : _Olho.aberto);
  final atento = abrindo != null && idade < 26;
  final olha = voz != VozEstado.quieto
      ? 0
      : atento
          ? const [-2, -1, 1, 2][math.min(3, math.max(0, abrindo.canteiro))]
          : const [0, 0, 1, 1, 0, -1, -1, 0][(f >> 4) % 8];
  final desce = voz == VozEstado.ouvindo ? -2 : (atento ? 2 : 0);
  // Rosto simples: olhos retângulo, piscar em arquinho e boquinha. De noite
  // o preto sumiria no céu escuro, então o rosto fica clarinho.
  desenharRosto(
    buf,
    olhosX: layout.olhosX,
    olhoY: layout.olhoY,
    u: layout.computador ? 4 : 3,
    cor: ceu == MomentoDoCeu.noite ? 'w' : 'x',
    fechado: modo != _Olho.aberto,
    falando: voz == VozEstado.falando && !semMovimento && f % 4 < 2,
    olha: olha,
    desce: desce,
  );


  for (final b in layout.bochechas) {
    buf.stamp(kBochecha, b[0], b[1]);
  }

  // Bichos vivos (andando pelo jardim) ou os três parados do desenho.
  if (bichos != null) {
    _carimbarBichos(buf, bichos, layout.w, chao);
  }
  const nomesBichos = ['gato', 'cao1', 'cao2'];
  for (var k = 0; bichos == null && k < layout.bichosX.length; k++) {
    final sp = kBichos[nomesBichos[k]]!;
    final bx = layout.bichosX[k];
    final pulo = alegre && (idade + k) % 4 < 2 ? 2 : 0;
    buf.stamp(sp, bx, math.max(chao(bx + 2), chao(bx + 8)) - sp.length - pulo + 1);
  }

  if (layout.computador && soCasaENoticias) {
    for (final m in layout.minis) {
      final sp = kMini[m[1]];
      buf.stamp(sp, m[0], chao(m[0] + 1) - sp.length + 1);
    }
    final correio = cartaNova ? kCorreio : kCorreioBaixo;
    final xc = layout.xNoticias;
    buf.stamp(correio, xc, chao(xc + 7) - correio.length + 1);
    final casa = kCasa
        .map((l) => l.replaceAll('j', salaAcesa ? 'y' : 'r'))
        .toList();
    final xk = layout.xCasa;
    buf.stamp(casa, xk, chao(xk + 5) - casa.length + 1);
  } else if (layout.computador) {
    const minis = [[4, 0], [30, 2], [57, 3], [84, 1], [116, 0], [120, 2], [146, 1], [168, 3], [224, 0]];
    for (final m in minis) {
      final sp = kMini[m[1]];
      buf.stamp(sp, m[0], chao(m[0] + 1) - sp.length + 1);
    }
    // A janela acesa da casinha acompanha a luz da sala.
    final casa = kCasa
        .map((l) => l.replaceAll('j', salaAcesa ? 'y' : 'r'))
        .toList();
    buf.stamp(casa, 183, chao(188) - casa.length + 1);
    for (final l in [
      [cartaNova ? kCorreio : kCorreioBaixo, 13],
      [kCavalete, 65],
      [kComputador, 150],
      [kBau, 209],
    ]) {
      final sp = l[0] as List<String>;
      final x = l[1] as int;
      buf.stamp(sp, x, chao(x + 7) - sp.length + 1);
    }
  }

  for (var i = 0; i < feitas.length && i < layout.plantasX.length; i++) {
    final nome = kOrdemFlores[i];
    final px = layout.plantasX[i];
    final abre = feitas[i] && !(abrindo?.canteiro == i && idade < 3);
    final meia = !abre && (i < meias.length && meias[i] || feitas[i]);
    final sp = kFlores[abre ? nome : (meia ? '${nome}M' : '${nome}B')]!;
    final x = px - (sp[0].length >> 1);
    final y = chao(px) - sp.length + 1;
    final vento = !semMovimento && (f + i * 7) % 20 < 6 ? 1 : 0;
    final topo = nome == 'cacto' ? 0 : 8;
    buf.stamp(sp.sublist(0, topo), x + vento, y);
    buf.stamp(sp.sublist(topo), x, y + topo);
    if (abrindo?.canteiro == i && idade < 10) {
      final r = 3 + idade;
      final pontos = [[-r, 0], [r, 0], [0, -r], [-r, -r], [r, -r], [-r, r >> 1], [r, r >> 1]];
      for (var k = 0; k < pontos.length; k++) {
        buf.set(px + pontos[k][0], y + 5 + pontos[k][1],
            const ['w', 'y', 'p'][(k + idade) % 3]);
      }
    }
  }
  return buf;
}

/// Carimba os bichos vivos em cima do chão, cada um no seu x (0 a 1).
void _carimbarBichos(PixelGrid buf, List<BichoNaCena> bichos, int w, int Function(int) chao) {
  for (final b in bichos) {
    final largura = b.largura;
    final x = (b.x * (w - largura)).round();
    final desenho = b.desenhoEm(x); // o quadro do trote vem da célula
    final pe = math.max(chao(x + 4), chao(x + largura - 5));
    buf.stamp(desenho, x, pe - desenho.length + 1);
  }
}

/// Faixa do jardim para o topo das telas internas: o chão-sorriso, as
/// florzinhas, as flores dos hábitos de hoje e os bichos andando. O céu
/// é a cor de fundo do topo; aqui vêm só os enfeites dele.
///
/// [reservaDireita] deixa livre o canto direito, onde fica o desenho da tela.
PixelGrid montarFaixa({
  required int w,
  required int h,
  required int quadro,
  required List<bool> feitas,
  List<bool> meias = const [],
  required List<BichoNaCena> bichos,
  MomentoDoCeu ceu = MomentoDoCeu.noite,
  int reservaDireita = 0,
  int livreDesde = 0,
  bool semMovimento = false,
  DateTime? agora,
}) {
  final buf = PixelGrid(w, h);
  final base = h - 6;
  // Sol e lua no arco do céu do topo, no pedaço livre entre o nome da tela e
  // o desenho da direita (para não passar por trás do texto).
  var xMin = math.max<int>(10, livreDesde + 6);
  final xMax = w - math.max<int>(10, reservaDireita + 6);
  if (xMax - xMin < 40) xMin = 10;
  carimbarAstro(buf, agora ?? DateTime.now(), xMin: xMin, xMax: xMax, yTopo: 1, yBaixo: math.max<int>(2, base - 12));
  final meio = (w - 1) / 2;
  int chao(int x) {
    final u = (x - meio) / meio;
    final v = math.max(0.0, 1 - u * u);
    return (base + 2 * v).round();
  }

  if (ceu == MomentoDoCeu.noite) {
    for (var k = 0; k < w ~/ 14; k++) {
      final x = (k * 37 + 11) % w;
      final y = 2 + (k * 13) % math.max<int>(3, base - 16);
      if ((quadro + k * 5) % 22 > 2) buf.set(x, y, k % 3 != 0 ? 'm' : 'y');
    }
  } else if (ceu == MomentoDoCeu.dia) {
    final passo = semMovimento ? 0 : quadro ~/ 8;
    for (final n in [[w ~/ 3, 3], [(w * .62).round(), 6]]) {
      buf.stamp(kNuvem, (n[0] + passo) % (w + 12) - 10, n[1]);
    }
  }

  for (var x = 0; x < w; x++) {
    final g = chao(x);
    final fim = [g + 2, chao(math.max(0, x - 1)), chao(math.min(w - 1, x + 1))].reduce(math.max);
    for (var y = g; y < h; y++) {
      buf.set(x, y, y < fim ? 'L' : 'n');
    }
  }

  // Florzinhas espalhadas e as flores dos hábitos de hoje.
  final usavel = math.max(40, w - reservaDireita);
  for (var k = 0; k * 23 + 6 < usavel; k++) {
    final x = k * 23 + 6;
    final sp = kMini[k % kMini.length];
    buf.stamp(sp, x, chao(x + 1) - sp.length + 1);
  }
  _carimbarBichos(buf, bichos, (usavel / JardimVivo.maxX * .95).round().clamp(40, w).toInt(), chao);
  const lugares = [.2, .38, .56, .72];
  for (var i = 0; i < feitas.length && i < lugares.length; i++) {
    final nome = kOrdemFlores[i];
    final meia = !feitas[i] && i < meias.length && meias[i];
    final sp = kFlores[feitas[i] ? nome : (meia ? '${nome}M' : '${nome}B')]!;
    final px = (lugares[i] * usavel).round();
    final x = px - (sp[0].length >> 1);
    final y = chao(px) - sp.length + 1;
    final vento = !semMovimento && (quadro + i * 7) % 20 < 6 ? 1 : 0;
    final topo = nome == 'cacto' ? 0 : 8;
    buf.stamp(sp.sublist(0, topo), x + vento, y);
    buf.stamp(sp.sublist(topo), x, y + topo);
  }
  return buf;
}

enum _Olho { aberto, feliz, piscando }


/// Onde o astro está agora: o sol entre 6h e 18h, a lua no resto. [t] vai de
/// 0 (nascendo, à esquerda) a 1 (se pondo, à direita); 0,5 é o meio-dia (sol)
/// ou a meia-noite (lua).
({bool sol, double t}) astroDoCeu(DateTime agora) {
  final h = agora.hour + agora.minute / 60;
  if (h >= 6 && h < 18) return (sol: true, t: (h - 6) / 12);
  return (sol: false, t: ((h - 18) % 24) / 12);
}

/// Carimba o sol ou a lua no arco: centro de [xMin] a [xMax], topo do
/// desenho de [yBaixo] (nas pontas) até [yTopo] (no alto do arco).
void carimbarAstro(PixelGrid buf, DateTime agora,
    {required int xMin, required int xMax, required int yTopo, required int yBaixo}) {
  final a = astroDoCeu(agora);
  final sp = a.sol ? kSol : kLua;
  final cx = xMin + (xMax - xMin) * a.t;
  final y = yTopo + (yBaixo - yTopo) * (1 - math.sin(math.pi * a.t));
  buf.stamp(sp, (cx - sp.first.length / 2).round(), y.round());
}
