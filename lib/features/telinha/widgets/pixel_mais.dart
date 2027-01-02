import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cadernos/data/caderno_providers.dart';
import '../pixel/pixel_grid.dart';
import '../pixel/sprites.dart';
import '../telinha_colors.dart';
import 'pixel_kit.dart';
import 'pixel_teclas.dart';

/// Um lugar que mora dentro do botão Mais (pedido de 01/01/2027): as telas
/// que não cabem na barra de teclas nem na fileira de lugares do iPhone.
class ItemDoMais {
  const ItemDoMais(this.rotulo, this.desenho, this.rota);

  final String rotulo;

  /// Desenho do jardim (letras de [kScenePalette]).
  final List<String> desenho;
  final String rota;
}

/// O que aparece na janela do Mais, na ordem. A academia ao ar livre entra
/// aqui quando existir.
const kItensDoMais = [
  ItemDoMais('Galeria', kCavalete, '/galeria'),
  ItemDoMais('Caderno', kCaderno, '/caderno'),
];

/// A tela aberta é uma das do Mais? (a tecla Mais fica acesa).
bool rotaDoMais(String location) =>
    kItensDoMais.any((i) => location == i.rota || location.startsWith('${i.rota}/'));

/// Abre a janela do Mais: no computador uma janela no meio da tela, no
/// iPhone uma folha que sobe de baixo. Tocar num lugar fecha e vai para ele.
Future<void> abrirMais(BuildContext context, void Function(String rota) ir) async {
  final String? rota;
  if (pixelLargo(context)) {
    rota = await showDialog<String>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const JanelaDoMais(),
        ),
      ),
    );
  } else {
    rota = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: PixelCores.fundoItem,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => const SafeArea(child: SizedBox(width: double.infinity, child: JanelaDoMais())),
    );
  }
  if (rota != null) ir(rota);
}

/// O conteúdo da janela do Mais: um quadradinho por lugar, com o desenho do
/// jardim, o nome e o número de novidades. Devolve a rota escolhida.
class JanelaDoMais extends ConsumerWidget {
  const JanelaDoMais({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prontas = ref.watch(ideiasProntasProvider);
    int contador(ItemDoMais i) => i.rota == '/caderno' ? prontas : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mais', style: PixelTexto.titulo(28)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final i in kItensDoMais)
                _QuadradoDoMais(
                  item: i,
                  contador: contador(i),
                  aoTocar: () => Navigator.of(context).pop(i.rota),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuadradoDoMais extends StatelessWidget {
  const _QuadradoDoMais({required this.item, required this.contador, required this.aoTocar});

  final ItemDoMais item;
  final int contador;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final largura = item.desenho.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    final grade = PixelGrid(largura, item.desenho.length)..stamp(item.desenho, 0, 0);
    return Semantics(
      button: true,
      label: contador > 0 ? '${item.rotulo}, $contador novas' : item.rotulo,
      child: Material(
        color: PixelCores.destaque,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoTocar,
          child: SizedBox(
            width: 104,
            height: 104,
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 56,
                      height: 44,
                      child: CustomPaint(
                        painter: PixelGridPainter(grid: grade, palette: kScenePalette, version: 0),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ExcludeSemantics(child: Text(item.rotulo, style: PixelTexto.corpo(tamanho: 15, peso: 700))),
                  ],
                ),
                if (contador > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: ExcludeSemantics(child: ContadorPixel(contador)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
