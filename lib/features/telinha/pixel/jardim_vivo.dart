import 'dart:math' as math;

/// Os bichos do Jedhai, vivendo no jardim da telinha (pedido de 28/12/2026):
/// andam para lá e para cá sem ordem certa, param, os cachorros cheiram o
/// chão e os gatos se lambem.
///
/// Um jardim só para o app todo: a Home e o topo das outras telas mostram
/// os mesmos bichos, no mesmo lugar, e eles continuam de onde estavam quando
/// você troca de tela.

enum Especie { cao, gato }

enum AcaoBicho { andando, parado, cheirando, lambendo }

class BichoVivo {
  BichoVivo({required this.nome, required this.especie, required this.x, required this.dir});

  final String nome;
  final Especie especie;

  /// Posição de 0 (esquerda) a 1 (direita) da faixa onde eles andam.
  double x;

  /// 1 = olhando para a direita, -1 = para a esquerda.
  int dir;

  AcaoBicho acao = AcaoBicho.parado;

  /// Quadros que faltam para trocar de ação.
  int resta = 0;

  /// Contador da animação (patas, rabo, língua).
  int passo = 0;
}

/// Um bicho pronto para carimbar na cena: desenho (já virado) e posição.
class BichoNaCena {
  const BichoNaCena(this.desenho, this.x);
  final List<String> desenho;

  /// Posição de 0 a 1, como em [BichoVivo.x].
  final double x;
}

class JardimVivo {
  JardimVivo._();

  static final JardimVivo instancia = JardimVivo._();

  /// Duração de um quadro da animação, igual ao relógio das telas.
  static const quadroMs = 160;

  /// Até onde eles andam (o canto direito é da casa e da caixa de correio).
  static const minX = .03;
  static const maxX = .78;

  final _rnd = math.Random();
  int _ultimo = -1;

  late final List<BichoVivo> bichos = [
    BichoVivo(nome: 'Balder', especie: Especie.cao, x: .14, dir: 1),
    BichoVivo(nome: 'Zuko', especie: Especie.cao, x: .52, dir: -1),
    BichoVivo(nome: 'Bartolomeu', especie: Especie.gato, x: .33, dir: 1),
    BichoVivo(nome: 'Nyako', especie: Especie.gato, x: .68, dir: -1),
  ];

  /// Avança o jardim até agora. Pode ser chamado por várias telas ao mesmo
  /// tempo: o tempo que já passou só conta uma vez.
  void atualizar({bool semMovimento = false}) {
    if (semMovimento) return;
    final agora = DateTime.now().millisecondsSinceEpoch;
    if (_ultimo < 0) _ultimo = agora;
    var passos = (agora - _ultimo) ~/ quadroMs;
    if (passos <= 0) return;
    _ultimo += passos * quadroMs;
    passos = math.min(passos, 60); // depois de muito tempo parado, não corre atrás
    for (var i = 0; i < passos; i++) {
      for (final b in bichos) {
        _passo(b);
      }
    }
  }

  void _passo(BichoVivo b) {
    b.passo++;
    if (b.resta <= 0) _escolher(b);
    b.resta--;
    if (b.acao != AcaoBicho.andando) return;
    final velocidade = b.especie == Especie.cao ? .0026 : .0019;
    b.x += velocidade * b.dir;
    if (b.x < minX) {
      b.x = minX;
      b.dir = 1;
    } else if (b.x > maxX) {
      b.x = maxX;
      b.dir = -1;
    }
  }

  void _escolher(BichoVivo b) {
    final sorte = _rnd.nextDouble();
    if (sorte < .5) {
      b.acao = AcaoBicho.andando;
      if (_rnd.nextDouble() < .45) b.dir = -b.dir;
      b.resta = 18 + _rnd.nextInt(55);
    } else if (sorte < .75) {
      b.acao = AcaoBicho.parado;
      b.resta = 12 + _rnd.nextInt(40);
    } else {
      b.acao = b.especie == Especie.cao ? AcaoBicho.cheirando : AcaoBicho.lambendo;
      b.resta = 16 + _rnd.nextInt(32);
    }
    b.passo = 0;
  }

  /// Os quatro bichos como estão agora, prontos para a cena.
  List<BichoNaCena> naCena() => [
        for (final b in bichos) BichoNaCena(desenhoDo(b), b.x),
      ];
}

/// Desenho do bicho no quadro atual, virado para onde ele olha.
List<String> desenhoDo(BichoVivo b) {
  final s = _sprites[b.nome]!;
  final List<String> base;
  switch (b.acao) {
    case AcaoBicho.andando:
      base = (b.passo ~/ 2).isEven ? s.andaA : s.andaB;
    case AcaoBicho.parado:
      // Cachorro abana o rabo; gato fica sentado quietinho.
      base = b.especie == Especie.cao && (b.passo ~/ 3).isOdd ? s.abana : s.parado;
    case AcaoBicho.cheirando:
    case AcaoBicho.lambendo:
      base = (b.passo ~/ 3).isEven ? s.acaoA : s.acaoB;
  }
  final virado = b.dir >= 0 ? base : [for (final l in base) l.split('').reversed.join()];
  return b.nome == 'Bartolomeu' ? _contorno(virado) : virado;
}

/// O Bartolomeu é todo preto: uma beirada lilás em cima, como luz da lua,
/// para ele não sumir no céu de noite.
List<String> _contorno(List<String> rows) {
  final w = rows.fold<int>(0, (m, l) => math.max(m, l.length));
  String at(int x, int y) => (y < 0 || y >= rows.length || x >= rows[y].length) ? '.' : rows[y][x];
  final out = <String>[];
  for (var y = -1; y < rows.length; y++) {
    final linha = StringBuffer();
    for (var x = 0; x < w; x++) {
      final c = at(x, y);
      linha.write(c == '.' && at(x, y + 1) == 'B' ? 'm' : c);
    }
    out.add(linha.toString());
  }
  return out;
}

class _Folhas {
  const _Folhas({required this.andaA, required this.andaB, required this.parado, required this.abana, required this.acaoA, required this.acaoB});
  final List<String> andaA;
  final List<String> andaB;
  final List<String> parado;
  final List<String> abana;
  final List<String> acaoA;
  final List<String> acaoB;
}

// Desenhos de lado, olhando para a direita. Letras da paleta da cena:
// a = cinza, A = cinza escuro, B = preto, w = branco, k = marrom,
// t = caramelo, x = olho/focinho, p = rosinha, y = amarelo, c = lilás.

// Balder: cachorro cinza com as patinhas brancas.
const _balder = _Folhas(
  andaA: ['..........AA..', '.........aaaa.', '.........aaxax', 'A........aaaa.', '.A.aaaaaaaaa..', '..aaaaaaaaaa..', '..aaaaaaaaaa..', '..a.a....a.a..', '..w.w....w.w..'],
  andaB: ['..........AA..', '.........aaaa.', '.........aaxax', 'A........aaaa.', '.A.aaaaaaaaa..', '..aaaaaaaaaa..', '..aaaaaaaaaa..', '...a.a..a.a...', '...w.w..w.w...'],
  parado: ['..........AA..', '.........aaaa.', '.........aaxax', 'A........aaaa.', '.A.aaaaaaaaa..', '..aaaaaaaaaa..', '..aaaaaaaaaa..', '..a.a....a.a..', '..w.w....w.w..'],
  abana: ['..........AA..', '.........aaaa.', 'A........aaxax', '.A.......aaaa.', '...aaaaaaaaa..', '..aaaaaaaaaa..', '..aaaaaaaaaa..', '..a.a....a.a..', '..w.w....w.w..'],
  acaoA: ['..............', '..............', '..............', 'A.............', '.A.aaaaaaaAA..', '..aaaaaaaaaaaa', '..aaaaaaaaaxaa', '..a.a....a.aax', '..w.w....w.w..'],
  acaoB: ['..............', '..............', '..............', 'A.............', '.A.aaaaaaaAA..', '..aaaaaaaaaaaa', '..aaaaaaaaaxaa', '..a.a....a.aa.', '..w.w....w.wx.'],
);

// Zuko: cachorro branco com mancha marrom sobre o olho esquerdo.
const _zuko = _Folhas(
  andaA: ['..........cc..', '.........wkkw.', '.........wkxwx', 'c........wwww.', '.c.wwwwwwwww..', '..wwwwwwwwww..', '..wwwwwwwwww..', '..w.w....w.w..', '..c.c....c.c..'],
  andaB: ['..........cc..', '.........wkkw.', '.........wkxwx', 'c........wwww.', '.c.wwwwwwwww..', '..wwwwwwwwww..', '..wwwwwwwwww..', '...w.w..w.w...', '...c.c..c.c...'],
  parado: ['..........cc..', '.........wkkw.', '.........wkxwx', 'c........wwww.', '.c.wwwwwwwww..', '..wwwwwwwwww..', '..wwwwwwwwww..', '..w.w....w.w..', '..c.c....c.c..'],
  abana: ['..........cc..', '.........wkkw.', 'c........wkxwx', '.c.......wwww.', '...wwwwwwwww..', '..wwwwwwwwww..', '..wwwwwwwwww..', '..w.w....w.w..', '..c.c....c.c..'],
  acaoA: ['..............', '..............', '..............', 'c.............', '.c.wwwwwwwcc..', '..wwwwwwwwkkww', '..wwwwwwwwkxww', '..w.w....w.wwx', '..c.c....c.c..'],
  acaoB: ['..............', '..............', '..............', 'c.............', '.c.wwwwwwwcc..', '..wwwwwwwwkkww', '..wwwwwwwwkxww', '..w.w....w.ww.', '..c.c....c.cx.'],
);

// Bartolomeu: gato todo preto com o nariz rosinha.
const _bartolomeu = _Folhas(
  andaA: ['.........B.B.', 'B........BBBB', 'B........ByBp', '.B.......BBBB', '.BBBBBBBBBBB.', '..BBBBBBBBB..', '..B.B...B.B..', '..B.B...B.B..'],
  andaB: ['.........B.B.', 'B........BBBB', 'B........ByBp', '.B.......BBBB', '.BBBBBBBBBBB.', '..BBBBBBBBB..', '...B.B.B.B...', '...B.B.B.B...'],
  parado: ['.........B.B.', '.........BBBB', '.........ByBp', 'B........BBBB', 'B.......BBBB.', '.B.BBBBBBBB..', '..BBBBBBBBB..', '..BB.BBBBBB..'],
  abana: ['.........B.B.', '.........BBBB', '.........ByBp', 'B........BBBB', 'B.......BBBB.', '.B.BBBBBBBB..', '..BBBBBBBBB..', '..BB.BBBBBB..'],
  acaoA: ['.........B.B.', '.........BBBB', '.........ByBB', 'B.......BBBpB', 'B.......BBBpB', '.B.BBBBBBBBB.', '..BBBBBBBBB..', '..BB.BBBBBB..'],
  acaoB: ['.........B.B.', '.........BBBB', '.........ByBB', 'B.......BBBBB', 'B.......BBBpB', '.B.BBBBBBBBB.', '..BBBBBBBBB..', '..BB.BBBBBB..'],
);

// Nyako: gato branco com mancha rajada na cabeça.
const _nyako = _Folhas(
  andaA: ['.........t.t.', 'w........tktk', 'w........kxtp', '.w.......wwww', '.wwwwwwwwwww.', '..wwwwwwwww..', '..w.w...w.w..', '..w.w...w.w..'],
  andaB: ['.........t.t.', 'w........tktk', 'w........kxtp', '.w.......wwww', '.wwwwwwwwwww.', '..wwwwwwwww..', '...w.w.w.w...', '...w.w.w.w...'],
  parado: ['.........t.t.', '.........tktk', '.........kxtp', 'w........wwww', 'w.......wwww.', '.w.wwwwwwww..', '..wwwwwwwww..', '..ww.wwwwww..'],
  abana: ['.........t.t.', '.........tktk', '.........kxtp', 'w........wwww', 'w.......wwww.', '.w.wwwwwwww..', '..wwwwwwwww..', '..ww.wwwwww..'],
  acaoA: ['.........t.t.', '.........tktk', '.........kxtw', 'w.......wwwpw', 'w.......wwwpw', '.w.wwwwwwwww.', '..wwwwwwwww..', '..ww.wwwwww..'],
  acaoB: ['.........t.t.', '.........tktk', '.........kxtw', 'w.......wwwww', 'w.......wwwpw', '.w.wwwwwwwww.', '..wwwwwwwww..', '..ww.wwwwww..'],
);

const _sprites = <String, _Folhas>{
  'Balder': _balder,
  'Zuko': _zuko,
  'Bartolomeu': _bartolomeu,
  'Nyako': _nyako,
};
