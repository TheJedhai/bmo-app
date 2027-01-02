import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/identity/identity_state.dart';
import '../../../core/widgets/bmo_frame.dart';
import '../../cadernos/data/caderno_providers.dart';
import '../pixel/pixel_grid.dart';
import '../pixel/sprites.dart';
import '../telinha_colors.dart';
import 'pixel_mais.dart';
import 'pixel_teclas.dart';

/// Corpo do aparelho da versão Pixel para as telas internas.
///
/// Faz o papel do [BmoFrame] + barra do topo + barra de navegação quando a
/// Home Pixel está ligada (`HOME_PIXEL=true`): corpo #59B29B, tela escura de
/// cantos redondos, um topo com o desenho do lugar e o nome da tela, e as
/// teclas do corpo embaixo (no computador, numa coluna à direita).
/// O conteúdo de cada tela continua sendo o de hoje.
class PixelChassis extends ConsumerWidget {
  const PixelChassis({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final computador = media.size.width >= kMobileBreakpoint;
    final vp = media.viewPadding;
    // Com o teclado aberto as teclas somem, para a tela usar o espaço todo.
    final teclado = media.viewInsets.bottom > 0;
    final coding = ref.watch(enabledFeaturesProvider).contains('coding');
    final topo = _topoDaTela(location);

    final tela = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TelinhaColors.tela,
        borderRadius: BorderRadius.circular(computador ? 40 : 34),
        border: Border.all(color: TelinhaColors.contorno, width: computador ? 5 : 4),
        boxShadow: [
          BoxShadow(
            color: TelinhaColors.corpoClaro,
            offset: Offset(0, computador ? 11 : 8),
          ),
        ],
      ),
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        removeLeft: true,
        removeRight: true,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!pixelTemTopoProprio(location)) _Topo(topo: topo, compacto: !computador),
              Expanded(
                // As telas refeitas não têm Scaffold próprio; este dá lugar
                // aos avisos rápidos (SnackBar) delas.
                child: pixelTemTopoProprio(location)
                    ? Scaffold(backgroundColor: Colors.transparent, body: child)
                    : child,
              ),
            ],
          ),
        ),
      ),
    );

    void ir(String rota) => context.go(rota);
    bool em(String prefixo) => location == prefixo || location.startsWith('$prefixo/');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: TelinhaColors.corpo,
        child: computador
            ? Padding(
                padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tela),
                    SizedBox(
                      width: 124,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(left: 12, top: 4, bottom: 12),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 13,
                          runSpacing: 13,
                          children: [
                            PixelTeclaLarga(rotulo: 'Início', icone: kIcones['inicio']!, aoTocar: () => ir('/')),
                            PixelTeclaLarga(rotulo: 'Missões', icone: kIcones['missoes']!, ativa: em('/missoes'), aoTocar: () => ir('/missoes')),
                            PixelTeclaLarga(rotulo: 'Hábitos', icone: kIcones['habitos']!, ativa: em('/habitos'), aoTocar: () => ir('/habitos')),
                            PixelTeclaLarga(rotulo: 'Calendário', icone: kIcones['cal']!, ativa: em('/calendario') || em('/calendarios'), aoTocar: () => ir('/calendario')),
                            PixelTeclaLarga(rotulo: 'Chat', icone: kIcones['chat']!, ativa: em('/chat'), aoTocar: () => ir('/chat')),
                            PixelTeclaLarga(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                            PixelTeclaLarga(rotulo: 'Notícias', icone: kIcones['noticias']!, ativa: em('/noticias'), aoTocar: () => ir('/noticias')),
                            PixelTeclaLarga(rotulo: 'Casa', icone: kIcones['casa']!, ativa: em('/casa'), aoTocar: () => ir('/casa')),
                            if (coding)
                              PixelTeclaLarga(rotulo: 'Coding', icone: kIcones['coding']!, ativa: em('/coding'), aoTocar: () => ir('/coding')),
                            PixelTeclaLarga(rotulo: 'Cofre', icone: kIcones['cofre']!, ativa: em('/cofre'), aoTocar: () => ir('/cofre')),
                            // Galeria e Caderno moram no Mais (pedido de 01/01/2027).
                            PixelTeclaLarga(
                              rotulo: 'Mais',
                              icone: kIcones['mais']!,
                              ativa: rotaDoMais(location),
                              contador: ref.watch(ideiasProntasProvider),
                              aoTocar: () => abrirMais(context, ir),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Padding(
                padding: EdgeInsets.fromLTRB(
                  math.max(10.0, vp.left),
                  vp.top + 8,
                  math.max(10.0, vp.right),
                  0,
                ),
                child: Column(
                  children: [
                    Expanded(child: tela),
                    if (!teclado)
                    Padding(
                      padding: EdgeInsets.fromLTRB(4, 14, 4, vp.bottom + 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          PixelTecla(rotulo: 'Início', icone: kIcones['inicio']!, aoTocar: () => ir('/')),
                          PixelTecla(rotulo: 'Missões', icone: kIcones['missoes']!, ativa: em('/missoes'), aoTocar: () => ir('/missoes')),
                          PixelTecla(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                          PixelTecla(rotulo: 'Chat', icone: kIcones['chat']!, ativa: em('/chat'), aoTocar: () => ir('/chat')),
                          PixelTecla(rotulo: 'Calendário', icone: kIcones['cal']!, ativa: em('/calendario') || em('/calendarios'), aoTocar: () => ir('/calendario')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Telas que já foram refeitas igual ao quadro e desenham o próprio topo
/// (olhos, nome e sorriso). As outras ganham o topo simples daqui.
const kRotasPixel = <String>{'/missoes', '/habitos', '/caderno', '/calendario', '/noticias', '/casa', '/cofre', '/galeria', '/coding', '/chat'};

bool pixelTemTopoProprio(String location) =>
    kRotasPixel.contains(location) || RegExp(r'^/coding/\d+/chat$').hasMatch(location);

/// Nome e desenho do topo de cada tela.
class _TopoInfo {
  const _TopoInfo(this.titulo, {this.sprite, this.icone, this.corIcone = TelinhaColors.textoCeu});
  final String titulo;
  final List<String>? sprite;
  final List<String>? icone;
  final Color corIcone;
}

_TopoInfo _topoDaTela(String location) {
  bool em(String p) => location == p || location.startsWith('$p/');
  if (em('/missoes')) return _TopoInfo('Missões', sprite: kFlores['tulipa']);
  if (em('/habitos')) return _TopoInfo('Hábitos', sprite: kFlores['sol']);
  if (em('/caderno')) return const _TopoInfo('Caderno', sprite: kCaderno);
  if (em('/calendarios')) return const _TopoInfo('Calendários', icone: _calendario, corIcone: TelinhaColors.azul);
  if (em('/calendario')) return const _TopoInfo('Calendário', icone: _calendario, corIcone: TelinhaColors.azul);
  if (em('/chat')) return _TopoInfo('Chat', icone: kIcones['chat'], corIcone: kScenePalette['p']!);
  if (em('/noticias')) return const _TopoInfo('Notícias', sprite: kCorreio);
  if (em('/casa')) return _TopoInfo('Casa', sprite: kCasa.map((l) => l.replaceAll('j', 'y')).toList());
  if (location.endsWith('/chat') && em('/coding')) return const _TopoInfo('Conversa do projeto', sprite: kComputador);
  if (em('/coding')) return const _TopoInfo('Coding', sprite: kComputador);
  if (em('/cofre')) return const _TopoInfo('Cofre', sprite: kBau);
  if (em('/galeria')) return const _TopoInfo('Galeria', sprite: kCavalete);
  return const _TopoInfo('BMO', icone: _rosto);
}

const _calendario = ['..#....#..', '##########', '##########', '#........#', '#.##..##.#', '#........#', '#.##..##.#', '#........#', '##########'];
const _rosto = ['.##.....##.', '.##.....##.', '.##.....##.', '...........', '..#.....#..', '...#####...'];

class _Topo extends StatelessWidget {
  const _Topo({required this.topo, required this.compacto});

  final _TopoInfo topo;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final altura = compacto ? 72.0 : 88.0;
    final sprite = topo.sprite;
    Widget desenho;
    if (sprite != null) {
      final w = sprite.fold<int>(0, (m, l) => l.length > m ? l.length : m);
      final grade = PixelGrid(w, sprite.length)..stamp(sprite, 0, 0);
      desenho = SizedBox(
        width: compacto ? 56 : 68,
        height: altura - 24,
        child: ExcludeSemantics(
          child: CustomPaint(
            painter: PixelGridPainter(grid: grade, palette: kScenePalette, version: 0),
          ),
        ),
      );
    } else {
      desenho = SizedBox(
        width: compacto ? 56 : 68,
        child: Center(
          child: PixelIcon(topo.icone ?? _rosto, color: topo.corIcone, cell: compacto ? 3.4 : 4),
        ),
      );
    }
    return Container(
      height: altura,
      color: TelinhaColors.rosto,
      padding: EdgeInsets.symmetric(horizontal: compacto ? 14 : 24),
      child: Row(
        children: [
          desenho,
          SizedBox(width: compacto ? 12 : 18),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                topo.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TelinhaText.fala.copyWith(fontSize: compacto ? 34 : 40, height: 1, color: TelinhaColors.textoCeu),
              ),
            ),
          ),
          const PixelAvisosAjustes(),
        ],
      ),
    );
  }
}
