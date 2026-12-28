import 'dart:math' as math;

import 'bichos_quadros.dart';

/// Os bichos do Jedhai, vivendo no jardim da telinha (pedido de 28/12/2026):
/// andam para lá e para cá sem ordem certa, param, os cachorros cheiram o
/// chão e os gatos se lambem.
///
/// Animação quadro a quadro (refeita em 28/12, depois da pesquisa):
/// - parados, ficam de frente, com os desenhos de antes (piscam, abanam o rabo);
/// - para andar, viram de lado e trotam em 4 quadros. O quadro vem da posição
///   na tela (uma célula por quadro), então as patas nunca escorregam;
/// - entre um estado e outro há um quadro de virar, nada de corte seco;
/// - cachorro cheira de lado: cabeça desce em dois tempos, focinho mexendo no
///   chão, às vezes dá uns passinhos e cheira de novo;
/// - gato senta de lado, levanta a pata até a boca e lambe, de olhos fechados.
///
/// Os quadros estão em bichos_quadros.dart, gerado por tools/bichos/quadros.py
/// (o mesmo script desenha as tiras para conferir).
///
/// Um jardim só para o app todo: a Home e o topo das outras telas mostram
/// os mesmos bichos, no mesmo lugar, e eles continuam de onde estavam quando
/// você troca de tela.

enum Especie { cao, gato }

/// O que o bicho está fazendo agora. Cada uma vira um ou mais quadros.
enum AcaoBicho {
  /// Sentado de frente (o desenho de antes).
  frente,

  /// Quadro de virar, entre a frente e o lado (ou para trocar de direção).
  virando,

  /// De pé, de lado, parado.
  pe,

  /// Trotando de lado.
  andando,

  /// Cachorro: cabeça no meio do caminho (descendo ou subindo).
  cabecaMeio,

  /// Cachorro: focinho no chão, cheirando.
  cheirando,

  /// Gato: sentado de lado.
  sentado,

  /// Gato: pata levantada (subindo ou descendo).
  pataSobe,

  /// Gato: lambendo a pata.
  lambendo,
}

/// Postura em que o bicho termina um roteiro, para o próximo começar dali.
enum _Postura { frente, pe, sentado }

class _Etapa {
  const _Etapa(this.acao, this.ticks, {this.vira = false});
  final AcaoBicho acao;
  final int ticks;

  /// Troca de direção quando esta etapa começa.
  final bool vira;
}

class BichoVivo {
  BichoVivo({required this.nome, required this.especie, required this.x, required this.dir});

  final String nome;
  final Especie especie;

  /// Posição de 0 (esquerda) a 1 (direita) da faixa onde eles andam.
  double x;

  /// 1 = olhando para a direita, -1 = para a esquerda.
  int dir;

  AcaoBicho acao = AcaoBicho.frente;

  /// Ticks que faltam na ação atual.
  int resta = 0;

  /// Ticks desde que a ação atual começou (focinho, língua).
  int passo = 0;

  /// Relógio próprio do bicho, para piscar e abanar o rabo sem sincronia.
  int idade = 0;

  final List<_Etapa> _roteiro = [];
  _Postura _postura = _Postura.frente;
}

/// Um bicho pronto para carimbar na cena: largura fixa e o desenho para
/// cada célula onde ele cair (o quadro do trote depende da célula).
class BichoNaCena {
  const BichoNaCena(this.desenhoEm, this.largura, this.x);

  /// Desenho do bicho quando o canto esquerdo dele cai na célula [celula].
  final List<String> Function(int celula) desenhoEm;

  /// Largura do desenho (igual em todos os quadros do bicho).
  final int largura;

  /// Posição de 0 a 1, como em [BichoVivo.x].
  final double x;
}

class JardimVivo {
  JardimVivo._();

  static final JardimVivo instancia = JardimVivo._();

  /// Duração de um tick: 10 por segundo.
  static const quadroMs = 100;

  /// Até onde eles andam (o canto direito é da casa e da caixa de correio).
  static const minX = .03;
  static const maxX = .78;

  final _rnd = math.Random();
  int _ultimo = -1;

  late final List<BichoVivo> bichos = [
    BichoVivo(nome: 'Balder', especie: Especie.cao, x: .14, dir: 1)..idade = 0,
    BichoVivo(nome: 'Zuko', especie: Especie.cao, x: .52, dir: -1)..idade = 17,
    BichoVivo(nome: 'Bartolomeu', especie: Especie.gato, x: .33, dir: 1)..idade = 34,
    BichoVivo(nome: 'Nyako', especie: Especie.gato, x: .68, dir: -1)..idade = 51,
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
    avancar(math.min(passos, 80)); // depois de muito tempo parado, não corre atrás
  }

  /// Avança [ticks] ticks de uma vez (também usado nos testes).
  void avancar(int ticks) {
    for (var i = 0; i < ticks; i++) {
      for (final b in bichos) {
        _tick(b);
      }
    }
  }

  void _tick(BichoVivo b) {
    b.idade++;
    b.passo++;
    b.resta--;
    if (b.resta <= 0) _proxima(b);
    if (b.acao != AcaoBicho.andando) return;
    // Uns 6 passos por segundo no cachorro e 4,5 no gato, na Home.
    final velocidade = b.especie == Especie.cao ? .0026 : .0019;
    b.x += velocidade * b.dir;
    if (b.x < minX || b.x > maxX) {
      b.x = b.x.clamp(minX, maxX).toDouble();
      // Chegou na beirada: vira (com o quadro de virar) e volta andando.
      b._roteiro.insert(0, _Etapa(AcaoBicho.andando, math.max(b.resta, 8)));
      _comecar(b, const _Etapa(AcaoBicho.virando, 3, vira: true));
    }
  }

  void _proxima(BichoVivo b) {
    if (b._roteiro.isEmpty) _escolher(b);
    _comecar(b, b._roteiro.removeAt(0));
  }

  void _comecar(BichoVivo b, _Etapa e) {
    if (e.vira) b.dir = -b.dir;
    b
      ..acao = e.acao
      ..resta = e.ticks
      ..passo = 0;
  }

  int _entre(int min, int max) => min + _rnd.nextInt(max - min + 1);

  /// Monta o próximo pedacinho de vida do bicho, sempre começando da
  /// postura em que ele está, com as transições no meio.
  void _escolher(BichoVivo b) {
    final r = b._roteiro;
    void poe(AcaoBicho a, int t, {bool vira = false}) => r.add(_Etapa(a, t, vira: vira));
    final sorte = _rnd.nextDouble();
    final cao = b.especie == Especie.cao;

    // Sai da postura atual para a de pé, de lado.
    void levantar() {
      switch (b._postura) {
        case _Postura.frente:
          poe(AcaoBicho.virando, 3);
          if (!cao) poe(AcaoBicho.sentado, 2);
        case _Postura.sentado:
          poe(AcaoBicho.sentado, 2);
        case _Postura.pe:
          break;
      }
      poe(AcaoBicho.pe, _entre(2, 4));
      b._postura = _Postura.pe;
    }

    void passear() {
      levantar();
      // Às vezes troca de direção antes de sair, virando no meio.
      if (_rnd.nextDouble() < .45) poe(AcaoBicho.virando, 3, vira: true);
      poe(AcaoBicho.andando, _entre(25, 90));
      poe(AcaoBicho.pe, _entre(3, 8));
    }

    if (cao) {
      if (sorte < .45) {
        passear();
      } else if (sorte < .75) {
        // Cheirar: desce a cabeça, fareja, às vezes anda um pouquinho e
        // cheira de novo, depois levanta a cabeça.
        levantar();
        final vezes = _rnd.nextDouble() < .5 ? 2 : 1;
        for (var i = 0; i < vezes; i++) {
          if (i > 0) {
            poe(AcaoBicho.andando, _entre(4, 8));
            poe(AcaoBicho.pe, 2);
          }
          poe(AcaoBicho.cabecaMeio, 2);
          poe(AcaoBicho.cheirando, _entre(14, 34));
          poe(AcaoBicho.cabecaMeio, 2);
        }
        poe(AcaoBicho.pe, _entre(4, 10));
      } else if (sorte < .87 || b._postura == _Postura.frente) {
        // Senta de frente um pouco (pisca e abana o rabo).
        if (b._postura != _Postura.frente) poe(AcaoBicho.virando, 3);
        poe(AcaoBicho.frente, _entre(30, 90));
        b._postura = _Postura.frente;
      } else {
        poe(AcaoBicho.pe, _entre(12, 30));
      }
      return;
    }

    // Gato.
    if (sorte < .4) {
      passear();
    } else if (sorte < .75) {
      // Senta de lado, levanta a pata e lambe, de olhos fechados.
      if (b._postura == _Postura.frente) poe(AcaoBicho.virando, 3);
      poe(AcaoBicho.sentado, _entre(3, 8));
      poe(AcaoBicho.pataSobe, 2);
      poe(AcaoBicho.lambendo, _entre(16, 40));
      poe(AcaoBicho.pataSobe, 2);
      poe(AcaoBicho.sentado, _entre(6, 20));
      b._postura = _Postura.sentado;
    } else {
      // Fica sentado de frente, olhando para a gente.
      if (b._postura != _Postura.frente) poe(AcaoBicho.sentado, 2);
      poe(AcaoBicho.frente, _entre(30, 100));
      b._postura = _Postura.frente;
    }
  }

  /// Os quatro bichos como estão agora, prontos para a cena.
  List<BichoNaCena> naCena() => [
        for (final b in bichos) BichoNaCena((celula) => desenhoDo(b, celula: celula), larguraDo(b), b.x),
      ];
}

/// Largura dos quadros do bicho (todos do mesmo tamanho).
int larguraDo(BichoVivo b) => kQuadrosBichos[b.nome]!['frente']!.first.length;

/// Nome do quadro que o bicho mostra agora.
String quadroDo(BichoVivo b, {int celula = 0}) {
  final cao = b.especie == Especie.cao;
  switch (b.acao) {
    case AcaoBicho.frente:
      if (b.idade % 41 < 2) return 'frente_pisca';
      // Cachorro abana o rabo de vez em quando; gato mexe a pontinha.
      if (cao) return (b.idade % 60 < 24 && (b.idade ~/ 2).isOdd) ? 'frente_rabo' : 'frente';
      return (b.idade % 53 < 4) ? 'frente_rabo' : 'frente';
    case AcaoBicho.virando:
      return 'virando';
    case AcaoBicho.pe:
      if (cao) return (b.idade ~/ 3).isOdd ? 'pe_rabo' : 'pe';
      return 'pe';
    case AcaoBicho.andando:
      // O quadro segue a célula: andou uma célula, troca um quadro.
      final i = ((celula * b.dir) % 4 + 4) % 4;
      return 'anda$i';
    case AcaoBicho.cabecaMeio:
      return cao ? 'cheira_meio' : 'senta';
    case AcaoBicho.cheirando:
      return cao ? ((b.passo ~/ 2).isEven ? 'cheira0' : 'cheira1') : 'senta';
    case AcaoBicho.sentado:
      if (cao) return 'pe';
      return (b.idade % 47 < 3) ? 'senta_rabo' : 'senta';
    case AcaoBicho.pataSobe:
      return cao ? 'pe' : 'pata_sobe';
    case AcaoBicho.lambendo:
      return cao ? 'pe' : ((b.passo ~/ 2).isEven ? 'lambe0' : 'lambe1');
  }
}

/// Desenho do bicho no quadro atual, virado para onde ele olha.
List<String> desenhoDo(BichoVivo b, {int celula = 0}) {
  final nome = quadroDo(b, celula: celula);
  final quadro = kQuadrosBichos[b.nome]![nome]!;
  // Os de frente não espelham (a mancha do Zuko fica no olho certo).
  final virado = (b.dir < 0 && !nome.startsWith('frente'))
      ? [for (final l in quadro) l.split('').reversed.join()]
      : quadro;
  return b.nome == 'Bartolomeu' ? _contorno(virado) : virado;
}

/// Contorno lilás em cima do gato preto, para ele não sumir no céu da noite.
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
