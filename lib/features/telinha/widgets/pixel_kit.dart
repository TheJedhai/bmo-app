import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/bmo_frame.dart';
import '../pixel/face_scene.dart';
import '../pixel/jardim_vivo.dart';
import '../pixel/rosto.dart';
import '../pixel/pixel_grid.dart';
import '../telinha_colors.dart';
import '../telinha_data.dart';

/// Peças comuns das telas internas da versão Pixel, copiadas do quadro
/// "App na telinha": topo com olhos e sorriso, botões, fichas, títulos e
/// os ícones de pixel.

// ------------------------------------------------------------------
// Cores e letras dos ícones
// ------------------------------------------------------------------

class PixelCores {
  // Cores na parte de baixo da tela; os tons do fundo ficam em CoresTela
  // (bmo_theme.dart). Com kTelaMenta (teste do menta, desligado) o texto
  // "creme" vira verde-escuro e as caixas, um menta mais forte.
  static const fundoItem = kTelaMenta ? Color(0xFFA6EBB5) : CoresTela.caixa; // botões e campos
  static const destaque = kTelaMenta ? Color(0xFF8FDDA2) : CoresTela.destaque; // item aberto / pedido
  static const roxo = kTelaMenta ? Color(0xFF59B29B) : CoresTela.borda;
  static const lilas = kTelaMenta ? Color(0xFF3E7A66) : CoresTela.suave;
  static const lilasClaro = Color(0xFFE4DEFF);
  /// Texto principal na tela.
  static const creme = kTelaMenta ? Color(0xFF143A31) : Color(0xFFFFF1D6);
  /// Creme de verdade (em cima do céu e nos desenhos), em qualquer tema.
  static const cremeFixo = Color(0xFFFFF1D6);
  static const lilasFixo = Color(0xFFC9C2F2);
  /// Item escolhido (dia, filtro, chave ligada): fundo e texto.
  static const escolhido = kTelaMenta ? Color(0xFF143A31) : Color(0xFFFFF1D6);
  static const escolhidoTinta = kTelaMenta ? Color(0xFFE8FFEC) : Color(0xFF14112F);
  static const tinta = Color(0xFF14112F);
  static const verde = Color(0xFF6BE39A);
  static const amarelo = Color(0xFFFFD25E);
  /// Amarelo para texto na tela (escurece no menta).
  static const amareloTexto = kTelaMenta ? Color(0xFF9A6A00) : Color(0xFFFFD25E);
  static const coral = Color(0xFFFF7A59);
  static const perigo = kTelaMenta ? Color(0xFFC2412D) : Color(0xFFFF9B8A);
  static const rosa = Color(0xFFFF8FB1);
  static const azul = Color(0xFF7CCBFF);
  static const forado = kTelaMenta ? Color(0xFF7FB29A) : CoresTela.fora;
}

/// Letras usadas nos ícones daqui.
const kKitPalette = <String, Color>{
  'n': Color(0xFF14112F),
  'w': Color(0xFFFFF1D6),
  'v': Color(0xFF6BE39A),
  'c': Color(0xFFFF7A59),
  'm': Color(0xFF8F5A4B),
  'y': Color(0xFFFFD25E),
  'b': Color(0xFF7CCBFF),
  'p': Color(0xFFFF8FB1),
  'r': Color(0xFF5B50B8),
  'l': Color(0xFFC9C2F2),
  't': Color(0xFFF0B98D),
  'q': Color(0xFF1B1745),
  'Q': Color(0xFF3A3180),
  'a': Color(0xFFA896FF),
  'd': Color(0xFFD9674A),
  'e': Color(0xFF143A31),
  's': Color(0xFF2C2568),
};

/// Ícones de uma cor só (pintados com a cor que for passada).
class PixelIcones {
  static const mais = ['....##....', '....##....', '....##....', '....##....', '##########', '##########', '....##....', '....##....', '....##....', '....##....'];
  static const pontos = ['.........', '##.##.##.', '##.##.##.', '.........'];
  static const setaEsq = ['...##', '..##.', '.##..', '##...', '.##..', '..##.', '...##'];
  static const setaDir = ['##...', '.##..', '..##.', '...##', '..##.', '.##..', '##...'];
  static const setaBaixo = ['##.....##', '.##...##.', '..##.##..', '...###...', '....#....'];
  static const filtro = ['###.######', '###.######', '..........', '######.###', '######.###', '..........', '##.#######', '##.#######'];
  static const coracao = ['.###.###.', '#########', '#########', '#########', '.#######.', '..#####..', '...###...', '....#....'];
  static const mic = ['...###...', '...###...', '...###...', '#..###..#', '#..###..#', '##.....##', '.##...##.', '..#####..', '....#....', '..#####..'];
  static const enviar = ['#.........', '###.......', '#####.....', '##.#####..', '##....####', '##.#####..', '#####.....', '###.......', '#.........'];
  static const tique = ['.........#', '........##', '##...##...', '###.##....', '.####.....', '..##......'];
  static const cadeado = ['..#####..', '.##...##.', '.##...##.', '.##...##.', '#########', '#########', '####.####', '####.####', '#########', '#########'];
  static const baixar = ['....##....', '....##....', '....##....', '.##.##.##.', '..######..', '...####...', '....##....', '..........', '##########', '##########'];
  static const lampada = ['...####...', '..######..', '.########.', '.########.', '.########.', '..######..', '...####...', '..........', '...####...', '...####...', '....##....'];
  static const estrela = ['.....#.....', '.....#.....', '....###....', '###########', '.#########.', '..#######..', '...#####...', '..###.###..', '..#.....#..'];
  static const bandeira = ['##......', '########', '########', '#######.', '########', '##......', '##......', '##......', '##......'];
  static const chat = ['.#########.', '###########', '##.##.##.##', '###########', '###########', '.#########.', '..###......', '..##.......', '..#........'];
}

/// Desenhos de várias cores (letras de [kKitPalette]).
class PixelDesenhos {
  static const caixaVazia = ['..rrrrrrrr..', '.rqqqqqqqqr.', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', 'rqqqqqqqqqqr', '.rqqqqqqqqr.', '..rrrrrrrr..'];
  static const caixaFeita = ['..vvvvvvvv..', '.vvvvvvvvvv.', 'vvvvvvvvvvvv', 'vvvvvvvvvvvv', 'vvvvvvvvvnvv', 'vvvvvvvvnnvv', 'vvnnvvvnnvvv', 'vvnnnvnnvvvv', 'vvvnnnnvvvvv', 'vvvvnnvvvvvv', '.vvvvvvvvvv.', '..vvvvvvvv..'];
  static const tulipa = ['....v...v...', '....vv.vv...', '.....vvv....', '......v.....', '..vv..v.....', '...vvvvv.vv.', '......vvv...', '......v.....', '.cccccccccc.', '.cccccccccc.', '..mmmmmmmm..', '..cccccccc..', '..cccccccc..', '...cccccc...'];
  static const calendario = ['..n.......n..', '.wnw.....wnw.', 'bbnbbbbbbbnbb', 'bbbbbbbbbbbbb', 'wwwwwwwwwwwww', 'wrwrwwrwrwrww', 'wwwwwwwwwwwww', 'wrwrwwcwrwrww', 'wwwwwccwwwwww', 'wrwrwwrwrwwww', 'wwwwwwwwwwwww', 'lllllllllllll'];
  static const casa = ['........c....mm..', '......ccccc..mm..', '....ccccccccccc..', '..ccccccccccccc..', 'ccccccccccccccccc', '..ttttttttttttt..', '..tyyyyttttmmmt..', '..tyyyyttttmmmt..', '..tyyyyttttmmmt..', '..tttttttttmymt..', '..tttttttttmmmt..', '..tttttttttmmmt..'];
  static const balao = ['..ppppppppppp..', '.ppppppppppppp.', 'ppppppppppppppp', 'pppnnppnnppnnpp', 'pppnnppnnppnnpp', 'ppppppppppppppp', 'ppppppppppppppp', '.ppppppppppppp.', '..ppppppppppp..', '....ppp........', '....pp.........', '....p..........'];
  static const monitor = ['.aaaaaaaaaaaaa.', 'aaaaaaaaaaaaaaa', 'aannnnnnnnnnnaa', 'aanvnnnnnnnnnaa', 'aannvnnnnnnnnaa', 'aanvnnvvvnnnnaa', 'aannnnnnnnnnnaa', 'aaaaaaaaaaaaaaa', '.aaaaaaaaaaaaa.', '.....rrrrr.....', '..lllllllllll..', '.llllllllllllll'];
  static const bau = ['..mmmmmmmmmmm..', '.mtttttttttttm.', 'mtttttttttttttm', 'mtttttyyytttttm', 'mmmmmmynymmmmmm', 'mtttttynytttttm', 'mtttttyyytttttm', 'mtttttttttttttm', 'mtttttttttttttm', 'mtttttttttttttm', 'mmmmmmmmmmmmmmm'];
  static const cavalete = ['.......m.......', '.mmmmmmmmmmmmm.', '.mbbbbbbbbbbbm.', '.mbbbbbbbyybbm.', '.mbbbbbbbyybbm.', '.mbbbvbbbbbbbm.', '.mbbvvvbbbvbbm.', '.mbvvvvvbvvvbm.', '.mvvvvvvvvvvvm.', '.mmmmmmmmmmmmm.', '....m..m..m....', '...m...m...m...', '..m....m....m..'];
  static const correio = ['............cc', '..yyyyyyy...cc', '.yyyyyyyyy..c.', 'yyyyyyyyyyy.c.', 'yywwwwwyyyycc.', 'yywnnnwyyyy...', 'yywwwwwyyyy...', 'yyyyyyyyyyy...', 'mmmmmmmmmmm...', '....mmm.......', '....mmm.......', '....mmm.......', '....mmm.......'];
}

// ------------------------------------------------------------------
// Desenho de pixel
// ------------------------------------------------------------------

/// Desenha linhas de letras com [kKitPalette] (ou a paleta dada).
class PixelDesenho extends StatelessWidget {
  const PixelDesenho(this.linhas, {super.key, required this.cell, this.paleta = kKitPalette});

  final List<String> linhas;
  final double cell;
  final Map<String, Color> paleta;

  @override
  Widget build(BuildContext context) {
    final w = linhas.fold<int>(0, (m, l) => math.max(m, l.length));
    final grade = PixelGrid(w, linhas.length)..stamp(linhas, 0, 0);
    return ExcludeSemantics(
      child: SizedBox(
        width: w * cell,
        height: linhas.length * cell,
        child: CustomPaint(painter: PixelGridPainter(grid: grade, palette: paleta, version: 0)),
      ),
    );
  }
}

/// Ícone de uma cor. Qualquer caractere diferente de '.' é pintado.
class PixelIcone extends StatelessWidget {
  const PixelIcone(this.linhas, {super.key, required this.cor, this.cell = 2});

  final List<String> linhas;
  final Color cor;
  final double cell;

  @override
  Widget build(BuildContext context) => PixelDesenho(
        [for (final l in linhas) l.replaceAll(RegExp(r'[^.]'), 'z')],
        cell: cell,
        paleta: {'z': cor},
      );
}

// ------------------------------------------------------------------
// Textos
// ------------------------------------------------------------------

class PixelTexto {
  static TextStyle titulo([double tamanho = 26, Color cor = PixelCores.creme]) => TextStyle(
        fontFamily: 'Jersey15',
        fontSize: tamanho,
        height: 32 / 26,
        color: cor,
      );

  static TextStyle corpo({double tamanho = 16.5, int peso = 600, Color cor = PixelCores.creme, double? altura}) =>
      TelinhaText.corpo(size: tamanho, weight: FontWeight.values[(peso ~/ 100).clamp(1, 9).toInt() - 1], color: cor)
          .copyWith(height: altura);
}

/// Largura a partir da qual a tela usa o layout de computador.
bool pixelLargo(BuildContext context) => MediaQuery.of(context).size.width >= kMobileBreakpoint;

// ------------------------------------------------------------------
// Topo das telas: olhos, nome, sorriso e o desenho do lugar
// ------------------------------------------------------------------

class PixelCabecalho extends ConsumerStatefulWidget {
  const PixelCabecalho({super.key, required this.titulo, this.sub, this.desenho, this.direita});

  final String titulo;
  final String? sub;

  /// Linhas de letras de [kKitPalette], desenhadas à direita.
  final List<String>? desenho;

  /// Algo a mais à direita, antes do desenho (por exemplo, um botão).
  final Widget? direita;

  @override
  ConsumerState<PixelCabecalho> createState() => _PixelCabecalhoState();
}

class _PixelCabecalhoState extends ConsumerState<PixelCabecalho> {
  Timer? _timer;
  int _f = 0;
  bool _parado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _parado = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_parado) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(milliseconds: JardimVivo.quadroMs), (_) {
        if (mounted) setState(() => _f++);  // _f conta ticks de 100 ms
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final largo = pixelLargo(context);
    // Mais alto que antes: embaixo do nome fica o jardim, com as flores das
    // missões de hoje e os bichos andando (pedido de 28/12/2026).
    final altura = largo ? 156.0 : 132.0;
    final olhoW = largo ? 150.0 : 105.0;
    final tituloX = largo ? 214.0 : 128.0;
    final cell = largo ? 5.0 : 3.0; // desenho da tela, à direita
    final celJardim = largo ? 4.0 : 3.0;
    final agora = DateTime.now();
    final feitas = [
      for (final c in ref.watch(canteirosProvider).valueOrNull ?? const <Canteiro>[]) c.feita,
    ];
    JardimVivo.instancia.atualizar(semMovimento: _parado);

    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth / celJardim).ceil().clamp(40, 1000).toInt();
      final h = (altura / celJardim).ceil();
      final larguraDesenho = widget.desenho == null
          ? 0.0
          : widget.desenho!.fold<int>(0, (m, l) => math.max(m, l.length)) * cell;
      final reserva = ((larguraDesenho + (largo ? 54 : 20) + 12) / celJardim).ceil();
      // Onde o texto do topo acaba (estimado pelo tamanho da letra), para o
      // sol e a lua andarem no céu livre depois dele.
      final larguraTexto = math.max(
        widget.titulo.length * (largo ? 46 : 34) * .62,
        (widget.sub ?? '').length * (largo ? 16 : 13.5) * .6,
      );
      final livreDesde = ((tituloX + larguraTexto + 16) / celJardim).ceil();
      final faixa = montarFaixa(
        w: w,
        h: h,
        quadro: _f * JardimVivo.quadroMs ~/ 160,
        feitas: feitas,
        bichos: JardimVivo.instancia.naCena(),
        ceu: momentoDoCeu(agora),
        agora: agora,
        reservaDireita: reserva,
        livreDesde: livreDesde,
        semMovimento: _parado,
      );
      return Container(
        height: altura,
        // O céu do topo acompanha o horário, como na Home.
        color: corDoCeu(agora),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: w * celJardim,
              height: h * celJardim,
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: PixelGridPainter(grid: faixa, palette: kScenePalette, version: _f),
                ),
              ),
            ),
            Positioned(
              left: largo ? 38 : 18,
              top: largo ? 12 : 14,
              width: olhoW,
              height: olhoW / 2,
              child: ExcludeSemantics(
                child: CustomPaint(painter: PixelGridPainter(grid: olhos(_f * JardimVivo.quadroMs ~/ 160, noite: momentoDoCeu(agora) == MomentoDoCeu.noite), palette: kKitPalette, version: _f)),
              ),
            ),
            Positioned(
              left: tituloX,
              top: largo ? 12 : 13,
              right: largo ? 140 : 70,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      widget.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PixelTexto.titulo(largo ? 46 : 34, PixelCores.cremeFixo).copyWith(height: largo ? 44 / 46 : 32 / 34),
                    ),
                  ),
                  if ((widget.sub ?? '').isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: largo ? 2 : 1),
                      child: Text(
                        widget.sub!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PixelTexto.corpo(tamanho: largo ? 16 : 13.5, cor: PixelCores.lilasFixo, altura: largo ? null : 17 / 13.5),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              right: largo ? 54 : 20,
              // Em pé no chão do jardim (a linha clara começa em h - 6).
              bottom: altura - (h - 6) * celJardim,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.direita != null) ...[widget.direita!, const SizedBox(width: 12)],
                  if (widget.desenho != null) PixelDesenho(widget.desenho!, cell: cell),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Chão do jardim que é o sorriso (sem voz, fica parado).
  static PixelGrid sorriso(int larg) {
    final g = PixelGrid(larg, 10);
    final meio = (larg - 1) / 2;
    int y(int x) {
      final u = (x - meio) / meio;
      final v = math.max(0.0, 1 - u * u);
      return (3 + 4 * v).round();
    }

    for (var x = 0; x < larg; x++) {
      final a = y(x);
      final b = math.max(a + 2, math.max(y(math.max(0, x - 1)), y(math.min(larg - 1, x + 1))));
      for (var k = a; k < 10; k++) {
        g.set(x, k, k < b ? 'w' : 's');
      }
    }
    return g;
  }

  /// Os olhos e a boquinha do BMO: olhos retângulo que olham de um lado
  /// para o outro, piscam em arquinho, e a boca sorrindo embaixo. De noite o
  /// rosto fica clarinho, para não sumir no céu escuro.
  static PixelGrid olhos(int f, {bool noite = false}) {
    final t = PixelGrid(30, 15);
    final pisca = f % 31 < 1 && f > 3;
    const passos = [0, 0, 1, 1, 0, -1, -1, 0];
    desenharRosto(
      t,
      olhosX: const [6, 22],
      olhoY: 4,
      u: 2,
      cor: noite ? 'w' : 'n',
      fechado: pisca,
      olha: passos[(f >> 4) % 8],
    );
    return t;
  }
}

// ------------------------------------------------------------------
// Botões e fichas
// ------------------------------------------------------------------

enum PixelBotaoTipo { normal, principal, perigo, claro, amarelo, solto }

class PixelBotao extends StatelessWidget {
  const PixelBotao({
    super.key,
    required this.rotulo,
    required this.aoTocar,
    this.icone,
    this.tipo = PixelBotaoTipo.normal,
    this.altura = 44,
  });

  final String rotulo;
  final VoidCallback? aoTocar;
  final List<String>? icone;
  final PixelBotaoTipo tipo;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final (fundo, tinta) = switch (tipo) {
      PixelBotaoTipo.principal => (PixelCores.verde, PixelCores.tinta),
      PixelBotaoTipo.perigo => (PixelCores.fundoItem, PixelCores.perigo),
      PixelBotaoTipo.claro => (PixelCores.escolhido, PixelCores.escolhidoTinta),
      PixelBotaoTipo.amarelo => (PixelCores.amarelo, PixelCores.tinta),
      PixelBotaoTipo.solto => (Colors.transparent, PixelCores.lilas),
      PixelBotaoTipo.normal => (PixelCores.fundoItem, PixelCores.creme),
    };
    return Opacity(
      opacity: aoTocar == null ? .55 : 1,
      child: Material(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: altura),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: LayoutBuilder(builder: (context, c) {
                final texto = Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: tinta),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icone != null) ...[PixelIcone(icone!, cor: tinta, cell: 2), const SizedBox(width: 9)],
                    // Com largura livre (dentro de uma Row) o texto não pode ser Flexible.
                    if (c.hasBoundedWidth) Flexible(child: texto) else texto,
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ficha de filtro (Hoje, Todas, Urgentes, uma pasta...).
class PixelFicha extends StatelessWidget {
  const PixelFicha({super.key, required this.rotulo, required this.ligada, required this.aoTocar, this.contagem});

  final String rotulo;
  final bool ligada;
  final VoidCallback aoTocar;
  final int? contagem;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: ligada,
      button: true,
      child: Material(
        color: ligada ? PixelCores.escolhido : PixelCores.fundoItem,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: aoTocar,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            alignment: Alignment.center,
            child: Text(
              rotulo,
              style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: ligada ? PixelCores.escolhidoTinta : PixelCores.creme),
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha da lista lateral do computador (Listas, Pastas, Dias...).
class PixelItemLista extends StatelessWidget {
  const PixelItemLista({super.key, required this.rotulo, required this.ligado, required this.aoTocar, this.direita});

  final String rotulo;
  final bool ligado;
  final VoidCallback aoTocar;
  final String? direita;

  @override
  Widget build(BuildContext context) {
    final tinta = ligado ? PixelCores.escolhidoTinta : PixelCores.creme;
    return Semantics(
      selected: ligado,
      button: true,
      child: Material(
        color: ligado ? PixelCores.escolhido : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: aoTocar,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 16, peso: 700, cor: tinta)),
                ),
                if (direita != null) Text(direita!, style: PixelTexto.corpo(tamanho: 15, cor: tinta)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mensagem simples de vazio, carregando ou erro.
class PixelAviso extends StatelessWidget {
  const PixelAviso(this.texto, {super.key, this.acao, this.rotuloAcao});

  final String texto;
  final VoidCallback? acao;
  final String? rotuloAcao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto, style: PixelTexto.corpo(tamanho: 16, cor: PixelCores.lilas)),
          if (acao != null) ...[
            const SizedBox(height: 10),
            PixelBotao(rotulo: rotuloAcao ?? 'Tentar de novo', aoTocar: acao),
          ],
        ],
      ),
    );
  }
}

/// Mensagem rápida no rodapé, no tom do Pixel.
void pixelAvisoRapido(BuildContext context, String texto) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      backgroundColor: PixelCores.fundoItem,
      content: Text(texto, style: PixelTexto.corpo(tamanho: 15)),
    ),
  );
}

/// Rostinho do BMO para o Chat: tela verdinha com os olhos retângulo e a
/// boquinha, no mesmo desenho do rosto da Home.
class PixelRostoBmo extends StatelessWidget {
  const PixelRostoBmo({super.key, this.size = 36});

  final double size;

  static final PixelGrid _grade = () {
    final g = PixelGrid(16, 16);
    desenharRosto(g, olhosX: const [4, 11], olhoY: 7, u: 1, cor: 'n');
    return g;
  }();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: Color(0xFFAAE7D5), shape: BoxShape.circle),
      child: ExcludeSemantics(
        child: CustomPaint(painter: PixelGridPainter(grid: _grade, palette: kKitPalette, version: 0)),
      ),
    );
  }
}
