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
///
/// São os mesmos desenhos de frente que já estavam na Home (gato e
/// cachorros), só com as cores de cada um e animados (pedido de 28/12/2026).
List<String> desenhoDo(BichoVivo b) {
  final f = _bichos[b.nome]!;
  final base = f.base;
  final List<String> quadro;
  switch (b.acao) {
    case AcaoBicho.andando:
      quadro = (b.passo ~/ 2).isEven ? base : _troca(base, base.length - 1, f.pernasB);
    case AcaoBicho.parado:
      // Cachorro abana o rabo; gato fica quietinho.
      quadro = b.especie == Especie.cao && (b.passo ~/ 3).isOdd ? _rabo(base) : base;
    case AcaoBicho.cheirando:
      // Abaixa a cabeça até o chão, uma e duas linhas, como quem fareja.
      quadro = _cabecaBaixa(base, (b.passo ~/ 3).isEven ? 1 : 2);
    case AcaoBicho.lambendo:
      // Fecha os olhos e põe a linguinha para fora e para dentro.
      final olhosFechados = _troca(base, f.linhaOlhos, f.olhosFechados);
      quadro = (b.passo ~/ 3).isEven ? _troca(olhosFechados, f.linhaOlhos + 2, f.lingua) : olhosFechados;
  }
  final virado = b.dir >= 0 ? quadro : [for (final l in quadro) l.split('').reversed.join()];
  return b.nome == 'Bartolomeu' ? _contorno(virado) : virado;
}

List<String> _troca(List<String> s, int linha, String nova) => [
      for (var i = 0; i < s.length; i++) i == linha ? nova : s[i],
    ];

/// Rabo um pouco mais alto (colunas da direita sobem uma linha).
List<String> _rabo(List<String> s) {
  final out = [...s];
  for (var y = 4; y < s.length - 2; y++) {
    final de = s[y + 1];
    out[y] = s[y].substring(0, 9) + de.substring(9);
  }
  return out;
}

/// Cabeça [n] linhas mais baixa: a cabeça (6 primeiras linhas) desce e o
/// corpo encolhe, os pés continuam no chão.
List<String> _cabecaBaixa(List<String> s, int n) {
  final vazio = '.' * s.first.length;
  return [
    for (var i = 0; i < n; i++) vazio,
    ...s.sublist(0, 6),
    ...s.sublist(6 + n),
  ];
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

class _Bicho {
  const _Bicho({
    required this.base,
    required this.pernasB,
    this.linhaOlhos = 3,
    this.olhosFechados = '',
    this.lingua = '',
  });

  /// Desenho de frente, parado (o mesmo formato dos bichos antigos).
  final List<String> base;

  /// Última linha no segundo passo da caminhada.
  final String pernasB;

  /// Gatos: linha dos olhos, a mesma linha com os olhos fechados e a linha
  /// de baixo do focinho com a língua.
  final int linhaOlhos;
  final String olhosFechados;
  final String lingua;
}

// Letras da paleta da cena: a = cinza, A = cinza escuro, B = preto,
// w = branco, k = marrom, t = caramelo, c = lilás, x = olho, p = rosinha,
// y = amarelo.

const _bichos = <String, _Bicho>{
  // Balder: o cachorro de antes, cinza, com as patinhas brancas.
  'Balder': _Bicho(
    base: ['..aaaaa....', '.AaaaaaaA..', 'AAaaaaaaAA.', 'AAaxaaxaAA.', 'AAaaaaaaAA.', '.AaaxxaaA..', '..aaaaaa..a', '..aaaaaa.aa', '..aaaaaaaaa', '..aaaaaaaa.', '..aaaaaaaa.', '..ww.ww.ww.'],
    pernasB: '...ww.ww.w.',
  ),
  // Zuko: o cachorro branco, com a mancha marrom sobre o olho esquerdo
  // (à direita de quem olha, porque ele está de frente).
  'Zuko': _Bicho(
    base: ['..wwwww....', '.cwwwwwwc..', 'ccwwwkkwcc.', 'ccwxwkxwcc.', 'ccwwwkkwcc.', '.cwwxxwwc..', '..wwwwww..w', '..wwwwww.ww', '..wwwwwwwww', '..wwwwwwww.', '..wwwwwwww.', '..cc.cc.cc.'],
    pernasB: '...cc.cc.c.',
  ),
  // Bartolomeu: o gato de antes, todo preto, olhos amarelos e nariz rosinha.
  'Bartolomeu': _Bicho(
    base: ['B.....B....', 'BB...BB....', 'BBBBBBB....', 'ByBBByB....', 'BBBpBBB..B.', '.BBBBB....B', '.BBBBBB...B', '.BBBBBBB..B', '.BBBBBBBB.B', '.BBBBBBBBB.', '.BB.BB.BB..'],
    pernasB: '..BB.BB.B..',
    olhosFechados: 'BBBBBBB....',
    lingua: '.BBpBB....B',
  ),
  // Nyako: o gato branco, com a mancha rajada no alto da cabeça.
  'Nyako': _Bicho(
    base: ['k.....k....', 'kt...tk....', 'wtktktw....', 'wxwwwxw....', 'wwwpwww..w.', '.wwwww....w', '.wwwwww...w', '.wwwwwww..w', '.wwwwwwww.w', '.wwwwwwwww.', '.cc.cc.cc..'],
    pernasB: '..cc.cc.c..',
    olhosFechados: 'wkwwwkw....',
    lingua: '.wwpww....w',
  ),
};
