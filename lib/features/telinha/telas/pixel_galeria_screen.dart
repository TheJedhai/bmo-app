import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/file_download.dart';
import '../../gallery/data/image_filename.dart';
import '../../gallery/data/image_model.dart';
import '../../gallery/providers/images_provider.dart';
import '../widgets/pixel_kit.dart';

/// Galeria no estilo Pixel (quadro "Galeria"): os desenhos em molduras,
/// e ao tocar um deles, o desenho grande com o que foi pedido, Salvar e
/// Apagar. Na versão antiga a galeria é uma janela; aqui é uma tela.
class PixelGaleriaScreen extends ConsumerStatefulWidget {
  const PixelGaleriaScreen({super.key});

  @override
  ConsumerState<PixelGaleriaScreen> createState() => _PixelGaleriaScreenState();
}

class _PixelGaleriaScreenState extends ConsumerState<PixelGaleriaScreen> {
  int? _vendo;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    // Busca de novo ao abrir, para os desenhos novos aparecerem.
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(imagesProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final largo = pixelLargo(context);
    final imagensAsync = ref.watch(imagesProvider);
    final imagens = imagensAsync.valueOrNull ?? const <GalleryImage>[];
    final prontas = imagens.where((i) => !i.isFailed).length;
    final sub = imagensAsync.isLoading && imagens.isEmpty
        ? 'abrindo a galeria...'
        : '$prontas ${prontas == 1 ? 'desenho seu' : 'desenhos seus'}';

    final GalleryImage? aberta = (_vendo == null ? null : imagens.where((i) => i.id == _vendo).firstOrNull) ??
        (largo && imagens.isNotEmpty ? imagens.first : null);

    final pedir = PixelBotao(
      rotulo: 'Pedir um desenho',
      icone: PixelIcones.chat,
      tipo: PixelBotaoTipo.principal,
      aoTocar: () => context.go('/chat'),
    );

    Widget grade(int colunas, double gap, double moldura) => imagensAsync.when(
          loading: () => const PixelAviso('Abrindo a galeria...'),
          error: (_, __) => PixelAviso('Não consegui abrir a galeria.', acao: () => ref.read(imagesProvider.notifier).refresh()),
          data: (lista) => lista.isEmpty
              ? const PixelAviso('Nenhum desenho ainda. Peça um ao BMO pela conversa.')
              : _Grade(
                  imagens: lista,
                  colunas: colunas,
                  gap: gap,
                  moldura: moldura,
                  escolhida: largo ? aberta?.id : null,
                  aoTocar: (i) => setState(() => _vendo = i.id),
                ),
        );

    final cabecalho = PixelCabecalho(titulo: 'Galeria', sub: sub, desenho: PixelDesenhos.cavalete);

    if (largo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 14, 40, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 150,
                    child: LayoutBuilder(
                      builder: (context, c) => ListView(
                        padding: const EdgeInsets.only(bottom: 30),
                        children: [
                          grade((c.maxWidth / 210).floor().clamp(2, 5).toInt(), 20, 8),
                          const SizedBox(height: 16),
                          Align(alignment: Alignment.centerLeft, child: pedir),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                  Expanded(
                    flex: 100,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        if (aberta != null) _Detalhe(imagem: aberta, salvando: _salvando, aoSalvar: () => _salvar(aberta), aoApagar: () => _apagar(aberta)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (aberta != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: PixelBotao(rotulo: 'Todos os desenhos', icone: PixelIcones.setaEsq, aoTocar: () => setState(() => _vendo = null)),
                ),
                const SizedBox(height: 10),
                _Detalhe(imagem: aberta, salvando: _salvando, aoSalvar: () => _salvar(aberta), aoApagar: () => _apagar(aberta)),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabecalho,
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(imagesProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [grade(2, 14, 6)],
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), child: Align(alignment: Alignment.centerLeft, child: pedir)),
      ],
    );
  }

  Future<void> _salvar(GalleryImage i) async {
    setState(() => _salvando = true);
    try {
      final bytes = await ref.read(imageBytesProvider(i.id).future);
      final mime = mimeTypeFromBytes(bytes);
      downloadBytes(bytes: bytes, fileName: galleryImageFileName(i, mime), mimeType: mime);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui salvar o desenho.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _apagar(GalleryImage i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Apagar o desenho?', style: PixelTexto.titulo()),
        content: Text('Não dá para desfazer.', style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas)),
        actions: [
          PixelBotao(rotulo: 'Cancelar', aoTocar: () => Navigator.of(ctx).pop(false)),
          PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(imagesProvider.notifier).deleteImage(i.id);
      if (mounted) setState(() => _vendo = null);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui apagar o desenho.');
    }
  }
}

const _meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
const _semana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

String _quando(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  final hoje = DateTime.now();
  final dia = DateTime(l.year, l.month, l.day);
  final diff = DateTime(hoje.year, hoje.month, hoje.day).difference(dia).inDays;
  final hora = '${l.hour}:${l.minute.toString().padLeft(2, '0')}';
  if (diff == 0) return 'hoje, $hora';
  if (diff == 1) return 'ontem, $hora';
  if (diff < 7) return '${_semana[l.weekday - 1]}, ${l.day}';
  return '${l.day} de ${_meses[l.month - 1]}';
}

/// Nome curto do desenho: o começo do pedido.
String _titulo(GalleryImage i) {
  final p = (i.prompt ?? '').trim();
  if (p.isEmpty) return 'Desenho ${i.id}';
  final palavras = p.split(RegExp(r'\s+'));
  final curto = palavras.take(5).join(' ');
  final t = palavras.length > 5 ? '$curto...' : curto;
  return t[0].toUpperCase() + t.substring(1);
}

class _Quadro extends ConsumerWidget {
  const _Quadro({required this.imagem});

  final GalleryImage imagem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (imagem.isGenerating) {
      return Container(
        color: PixelCores.fundoItem,
        alignment: Alignment.center,
        child: Text('desenhando...', style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
      );
    }
    if (imagem.isFailed) {
      return Container(
        color: PixelCores.fundoItem,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Text('Esse não deu certo', textAlign: TextAlign.center, style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.perigo)),
      );
    }
    final bytes = ref.watch(imageBytesProvider(imagem.id));
    return bytes.when(
      loading: () => const ColoredBox(color: PixelCores.fundoItem),
      error: (_, __) => Container(color: PixelCores.fundoItem, alignment: Alignment.center, child: const PixelDesenho(PixelDesenhos.cavalete, cell: 3)),
      data: (b) => Image.memory(b, fit: BoxFit.cover, filterQuality: FilterQuality.none, gaplessPlayback: true),
    );
  }
}

class _Grade extends StatelessWidget {
  const _Grade({required this.imagens, required this.colunas, required this.gap, required this.moldura, required this.escolhida, required this.aoTocar});

  final List<GalleryImage> imagens;
  final int colunas;
  final double gap;
  final double moldura;
  final int? escolhida;
  final ValueChanged<GalleryImage> aoTocar;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: imagens.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: colunas, mainAxisSpacing: gap, crossAxisSpacing: gap),
      itemBuilder: (context, n) {
        final i = imagens[n];
        return Semantics(
          button: true,
          selected: escolhida == i.id,
          label: _titulo(i),
          child: Material(
            color: escolhida == i.id ? PixelCores.amarelo : kKitPalette['m'],
            child: InkWell(
              onTap: () => aoTocar(i),
              child: Padding(padding: EdgeInsets.all(moldura), child: _Quadro(imagem: i)),
            ),
          ),
        );
      },
    );
  }
}

class _Detalhe extends StatelessWidget {
  const _Detalhe({required this.imagem, required this.salvando, required this.aoSalvar, required this.aoApagar});

  final GalleryImage imagem;
  final bool salvando;
  final VoidCallback aoSalvar;
  final VoidCallback aoApagar;

  @override
  Widget build(BuildContext context) {
    final pedido = (imagem.prompt ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: kKitPalette['m'],
          padding: const EdgeInsets.all(10),
          child: AspectRatio(aspectRatio: 1, child: _Quadro(imagem: imagem)),
        ),
        const SizedBox(height: 12),
        Semantics(header: true, child: Text(_titulo(imagem), style: PixelTexto.titulo(30).copyWith(height: 1))),
        const SizedBox(height: 6),
        Text(_quando(imagem.createdAt), style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
        if (pedido.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('O que você pediu', style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: PixelCores.amareloTexto)),
                const SizedBox(height: 3),
                Text(pedido, style: PixelTexto.corpo(tamanho: 16, altura: 23 / 16)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            PixelBotao(
              rotulo: salvando ? 'Salvando...' : 'Salvar',
              icone: PixelIcones.baixar,
              tipo: PixelBotaoTipo.principal,
              aoTocar: salvando || !imagem.isDone ? null : aoSalvar,
            ),
            const SizedBox(width: 10),
            PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: aoApagar),
          ],
        ),
      ],
    );
  }
}
