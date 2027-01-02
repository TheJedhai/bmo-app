import 'package:flutter/material.dart';

import '../../routines/widgets/notifications_bell.dart';
import '../../settings/widgets/settings_modal.dart';
import '../pixel/pixel_grid.dart';
import '../pixel/sprites.dart';
import '../telinha_colors.dart';

/// Avisos e ajustes. O sino reaproveita o widget atual (badge e diálogo);
/// só o desenho do ícone ainda é o antigo.
class PixelAvisosAjustes extends StatelessWidget {
  const PixelAvisosAjustes({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NotificationsBell(size: 44, iconSize: 22),
        const SizedBox(width: 2),
        Semantics(
          button: true,
          label: 'Ajustes e perfil',
          child: InkWell(
            onTap: () => showSettingsModal(context),
            borderRadius: BorderRadius.circular(22),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: PixelIcon(kIcones['ajustes']!, color: TelinhaColors.textoCeu, cell: 2.3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tecla do corpo do aparelho (iPhone): afunda 4 px quando apertada.
class PixelTecla extends StatefulWidget {
  const PixelTecla({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.ativa = false,
    this.grande = false,
  });

  final String rotulo;
  final List<String> icone;
  final VoidCallback aoTocar;
  final bool ativa;
  final bool grande;

  @override
  State<PixelTecla> createState() => _PixelTeclaState();
}

class _PixelTeclaState extends State<PixelTecla> {
  bool _apertada = false;

  @override
  Widget build(BuildContext context) {
    final largura = widget.grande ? 82.0 : 56.0;
    final altura = widget.grande ? 52.0 : 48.0;
    final sombra = widget.grande ? 6.0 : 5.0;
    final fundo = widget.grande
        ? TelinhaColors.amarelo
        : widget.ativa
            ? TelinhaColors.teclaAtiva
            : TelinhaColors.tecla;
    return Semantics(
      button: true,
      selected: widget.ativa,
      label: widget.rotulo,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _apertada = true),
        onTapCancel: () => setState(() => _apertada = false),
        onTapUp: (_) => setState(() => _apertada = false),
        onTap: widget.aoTocar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: largura,
              height: altura + sombra,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: altura,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: TelinhaColors.corpoSombra,
                        borderRadius: BorderRadius.circular(altura / 2.2),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _apertada ? sombra - 1 : 0,
                    height: altura,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fundo,
                        borderRadius: BorderRadius.circular(altura / 2.2),
                      ),
                      child: Center(
                        child: PixelIcon(widget.icone, color: TelinhaColors.teclaTinta, cell: 2.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(widget.rotulo,
                  style: TelinhaText.corpo(size: 13, weight: FontWeight.w700, color: TelinhaColors.teclaTinta)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tecla da coluna do computador: ícone e rótulo dentro.
class PixelTeclaLarga extends StatelessWidget {
  const PixelTeclaLarga({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.ativa = false,
    this.grande = false,
    this.contador = 0,
  });

  final String rotulo;
  final List<String> icone;
  final VoidCallback aoTocar;
  final bool ativa;
  final bool grande;

  /// Novidades: aparece uma bolinha com o número no canto da tecla.
  final int contador;

  @override
  Widget build(BuildContext context) {
    final altura = grande ? 82.0 : 54.0;
    final fundo = grande
        ? TelinhaColors.amarelo
        : ativa
            ? TelinhaColors.teclaAtiva
            : TelinhaColors.tecla;
    return Semantics(
      button: true,
      selected: ativa,
      label: contador > 0 ? '$rotulo, $contador novas' : rotulo,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            height: altura,
            decoration: BoxDecoration(
              color: fundo,
              borderRadius: BorderRadius.circular(grande ? 30 : 16),
              boxShadow: [
                BoxShadow(color: TelinhaColors.corpoSombra, offset: Offset(0, grande ? 6 : 5)),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(grande ? 30 : 16),
                onTap: aoTocar,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PixelIcon(icone, color: TelinhaColors.teclaTinta, cell: grande ? 3.4 : 2.2),
                    const SizedBox(height: 4),
                    ExcludeSemantics(
                      child: Text(rotulo,
                          style: TelinhaText.corpo(size: 13, weight: FontWeight.w700, color: TelinhaColors.teclaTinta)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (contador > 0)
            Positioned(right: -6, top: -6, child: ExcludeSemantics(child: ContadorPixel(contador))),
        ],
      ),
    );
  }
}

/// Bolinha coral com o número de novidades (teclas e janela do Mais).
class ContadorPixel extends StatelessWidget {
  const ContadorPixel(this.n, {super.key});

  final int n;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      decoration: BoxDecoration(color: TelinhaColors.coral, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: Text(
        n > 99 ? '99+' : '$n',
        style: TelinhaText.corpo(size: 12, weight: FontWeight.w800, color: TelinhaColors.textoCeu),
      ),
    );
  }
}
