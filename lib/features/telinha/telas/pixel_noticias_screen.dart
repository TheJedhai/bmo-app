import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../rss/data/image_proxy.dart';
import '../../rss/data/models/article.dart';
import '../../rss/data/models/feed.dart';
import '../../rss/data/rss_providers.dart';
import '../../rss/presentation/helpers.dart';
import '../../rss/presentation/selected_view_provider.dart';
import '../../rss/presentation/widgets/article_detail_modal.dart';
import '../../rss/presentation/widgets/feed_form_modal.dart';
import '../widgets/pixel_kit.dart';

/// Notícias no estilo Pixel (quadro "Notícias"): fichas de filtro, a
/// notícia de capa, a lista e a leitura na própria tela. "Ler completo"
/// abre a leitura antiga, com o texto inteiro e o resumo do BMO.
class PixelNoticiasScreen extends ConsumerStatefulWidget {
  const PixelNoticiasScreen({super.key, this.articleId});

  /// Deep link vindo da Home ou de um aviso: abre essa notícia.
  final int? articleId;

  @override
  ConsumerState<PixelNoticiasScreen> createState() => _PixelNoticiasScreenState();
}

class _PixelNoticiasScreenState extends ConsumerState<PixelNoticiasScreen> {
  Article? _lendo;
  bool _resumindo = false;

  @override
  void initState() {
    super.initState();
    final id = widget.articleId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final a = await ref.read(rssRepositoryProvider).getArticle(id);
          if (mounted) _abrir(a);
        } catch (_) {
          // Link para uma notícia que não existe mais: fica na lista.
        }
        if (mounted) context.replace('/noticias');
      });
    }
  }

  ArticlesFilter get _filtro => viewToFilter(ref.read(currentRssViewProvider));

  @override
  Widget build(BuildContext context) {
    final vista = ref.watch(currentRssViewProvider);
    final filtro = viewToFilter(vista);
    final feeds = ref.watch(feedsProvider).valueOrNull ?? const <Feed>[];
    final nomes = {for (final f in feeds) f.id: f.title};
    final naoLidas = ref.watch(unreadCountProvider).valueOrNull;
    final artigosAsync = ref.watch(articlesProvider(filtro));
    final notifier = ref.read(articlesProvider(filtro).notifier);
    final largo = pixelLargo(context);

    // A notícia aberta acompanha a lista (estrela, lida).
    final lista = artigosAsync.valueOrNull ?? const <Article>[];
    final aberta = _lendo == null ? null : lista.where((a) => a.id == _lendo!.id).firstOrNull ?? _lendo;

    final sub = naoLidas == null ? null : (naoLidas == 0 ? 'Tudo lido' : '$naoLidas ${naoLidas == 1 ? 'nova' : 'novas'} para ler');

    final opcoes = <(String, RssView, int?)>[
      ('Todas', const AllArticles(), null),
      ('Não lidas', const UnreadArticles(), naoLidas),
      ('Favoritas', const StarredArticles(), null),
    ];
    bool ligada(RssView v) => switch ((v, vista)) {
          (AllArticles(), AllArticles()) => true,
          (UnreadArticles(), UnreadArticles()) => true,
          (StarredArticles(), StarredArticles()) => true,
          (FeedView(feedId: final a), FeedView(feedId: final b)) => a == b,
          _ => false,
        };
    void escolher(RssView v) {
      ref.read(currentRssViewProvider.notifier).setView(v);
      if (!largo) setState(() => _lendo = null);
    }

    String fonteHora(Article a) {
      final fonte = nomes[a.feedId] ?? 'Notícias';
      final quando = a.publishedAt ?? a.createdAt;
      return '$fonte, ${formatRelativeDate(quando.toLocal())}';
    }

    final itens = artigosAsync.when<List<Widget>>(
      loading: () => const [PixelAviso('Carregando as notícias...')],
      error: (e, _) => [PixelAviso('Não consegui carregar as notícias.', acao: () => notifier.refresh())],
      data: (artigos) {
        if (artigos.isEmpty) return const [PixelAviso('Nada por aqui. Troque o filtro para ver outras notícias.')];
        final linhas = <Widget>[];
        for (var i = 0; i < artigos.length; i++) {
          final a = artigos[i];
          if (i == 0 && !largo) {
            linhas.add(_Capa(artigo: a, legenda: fonteHora(a), aoTocar: () => _abrir(a)));
          } else {
            linhas.add(_LinhaNoticia(artigo: a, legenda: fonteHora(a), escolhida: aberta?.id == a.id, aoTocar: () => _abrir(a)));
          }
        }
        if (notifier.hasMore) {
          linhas.add(Align(alignment: Alignment.centerLeft, child: PixelBotao(rotulo: 'Ver mais', aoTocar: () => notifier.loadMore())));
        }
        return linhas;
      },
    );

    final marcarLidas = PixelBotao(
      rotulo: largo ? 'Marcar todas como lidas' : 'Marcar como lidas',
      aoTocar: () async {
        await notifier.markMultipleRead(
          feedId: filtro.feedId,
          isStarred: filtro.isStarred,
          titleContains: filtro.titleContains,
        );
        ref.invalidate(unreadCountProvider);
      },
    );

    final cabecalho = PixelCabecalho(titulo: 'Notícias', sub: sub, desenho: PixelDesenhos.correio);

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
                  SizedBox(
                    width: 200,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Ler', style: PixelTexto.titulo(28))),
                        for (final (nome, v, n) in opcoes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PixelItemLista(rotulo: nome, ligado: ligada(v), direita: n == null ? null : '$n', aoTocar: () => escolher(v)),
                          ),
                        const SizedBox(height: 12),
                        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Fontes', style: PixelTexto.titulo(28))),
                        for (final f in feeds)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PixelItemLista(rotulo: f.title, ligado: ligada(FeedView(f.id)), aoTocar: () => escolher(FeedView(f.id))),
                          ),
                        const SizedBox(height: 8),
                        Align(alignment: Alignment.centerLeft, child: PixelBotao(rotulo: 'Nova fonte', icone: PixelIcones.mais, aoTocar: _novaFonte)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 36),
                  Expanded(
                    flex: 100,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Align(alignment: Alignment.centerLeft, child: marcarLidas),
                        const SizedBox(height: 10),
                        for (final w in itens) Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
                      ],
                    ),
                  ),
                  if (aberta != null) ...[
                    const SizedBox(width: 36),
                    Expanded(
                      flex: 115,
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 30),
                        children: [_Leitura(artigo: aberta, legenda: fonteHora(aberta), largo: true, resumindo: _resumindo, aoFavoritar: () => _favoritar(aberta), aoResumir: () => _resumir(aberta), aoLerCompleto: () => _lerCompleto(aberta))],
                      ),
                    ),
                  ],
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
                  child: PixelBotao(rotulo: 'Todas as notícias', icone: PixelIcones.setaEsq, aoTocar: () => setState(() => _lendo = null)),
                ),
                const SizedBox(height: 10),
                _Leitura(artigo: aberta, legenda: fonteHora(aberta), largo: false, resumindo: _resumindo, aoFavoritar: () => _favoritar(aberta), aoResumir: () => _resumir(aberta), aoLerCompleto: () => _lerCompleto(aberta)),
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
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            children: [
              for (final (nome, v, _) in opcoes)
                Padding(padding: const EdgeInsets.only(right: 8), child: PixelFicha(rotulo: nome, ligada: ligada(v), aoTocar: () => escolher(v))),
              for (final f in feeds)
                Padding(padding: const EdgeInsets.only(right: 8), child: PixelFicha(rotulo: f.title, ligada: ligada(FeedView(f.id)), aoTocar: () => escolher(FeedView(f.id)))),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => notifier.refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              children: [for (final w in itens) Padding(padding: const EdgeInsets.only(bottom: 10), child: w)],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Row(
            children: [
              Expanded(child: marcarLidas),
              const SizedBox(width: 10),
              Expanded(child: PixelBotao(rotulo: 'Nova fonte', icone: PixelIcones.mais, aoTocar: _novaFonte)),
            ],
          ),
        ),
      ],
    );
  }

  void _abrir(Article a) {
    setState(() => _lendo = a);
    if (!a.isRead) {
      ref.read(articlesProvider(_filtro).notifier).markRead(a.id, read: true).then((_) {
        if (mounted) ref.invalidate(unreadCountProvider);
      }).catchError((_) {});
    }
  }

  Future<void> _favoritar(Article a) async {
    try {
      final novo = await ref.read(articlesProvider(_filtro).notifier).toggleStar(a.id);
      if (mounted) setState(() => _lendo = novo);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui favoritar agora.');
    }
  }

  Future<void> _resumir(Article a) async {
    setState(() => _resumindo = true);
    try {
      await ref.read(articlesProvider(_filtro).notifier).summarize(a.id);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui resumir agora.');
    }
    if (mounted) setState(() => _resumindo = false);
  }

  void _lerCompleto(Article a) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => ArticleDetailModal(article: a, filter: _filtro),
    );
  }

  void _novaFonte() {
    showDialog<void>(context: context, barrierColor: Colors.black54, builder: (_) => const FeedFormModal());
  }
}

// ---------------- Peças ----------------

/// Quadradinho amarelo das notícias ainda não lidas.
class _Nova extends StatelessWidget {
  const _Nova();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8, bottom: 1),
        child: Container(width: 9, height: 9, color: PixelCores.amarelo),
      );
}

/// Foto da notícia, ou o desenho do correio quando ela não tem foto.
class _Foto extends StatelessWidget {
  const _Foto({required this.url, required this.altura, this.largura, this.cell = 3});

  final String? url;
  final double altura;
  final double? largura;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final vazio = Container(
      color: PixelCores.fundoItem,
      alignment: Alignment.center,
      child: PixelDesenho(PixelDesenhos.correio, cell: cell),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: altura,
        width: largura,
        child: (url == null || url!.isEmpty)
            ? vazio
            : Image.network(
                articleImageProxyUrl(url!),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
                errorBuilder: (_, __, ___) => vazio,
              ),
      ),
    );
  }
}

class _Capa extends StatelessWidget {
  const _Capa({required this.artigo, required this.legenda, required this.aoTocar});

  final Article artigo;
  final String legenda;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Foto(url: artigo.imageUrl, altura: 170),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(children: [
              if (!artigo.isRead) const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Nova()),
              TextSpan(text: artigo.title),
            ]),
            style: PixelTexto.titulo(26).copyWith(height: 27 / 26),
          ),
          const SizedBox(height: 4),
          Text(legenda, style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas, altura: 18 / 14)),
        ],
      ),
    );
  }
}

class _LinhaNoticia extends StatelessWidget {
  const _LinhaNoticia({required this.artigo, required this.legenda, required this.escolhida, required this.aoTocar});

  final Article artigo;
  final String legenda;
  final bool escolhida;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tinta = escolhida ? PixelCores.escolhidoTinta : PixelCores.creme;
    return Material(
      color: escolhida ? PixelCores.escolhido : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              _Foto(url: artigo.imageUrl, altura: 64, largura: 76, cell: 2),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        if (!artigo.isRead) const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Nova()),
                        TextSpan(text: artigo.title),
                      ]),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: PixelTexto.corpo(tamanho: 16, cor: tinta, altura: 20 / 16),
                    ),
                    const SizedBox(height: 3),
                    Text(legenda, style: PixelTexto.corpo(tamanho: 14, cor: escolhida ? PixelCores.escolhidoTinta : PixelCores.lilas, altura: 18 / 14)),
                  ],
                ),
              ),
              if (artigo.isStarred)
                Padding(padding: const EdgeInsets.only(left: 6), child: PixelIcone(PixelIcones.coracao, cor: PixelCores.rosa, cell: 2)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Leitura extends StatelessWidget {
  const _Leitura({
    required this.artigo,
    required this.legenda,
    required this.largo,
    required this.resumindo,
    required this.aoFavoritar,
    required this.aoResumir,
    required this.aoLerCompleto,
  });

  final Article artigo;
  final String legenda;
  final bool largo;
  final bool resumindo;
  final VoidCallback aoFavoritar;
  final VoidCallback aoResumir;
  final VoidCallback aoLerCompleto;

  @override
  Widget build(BuildContext context) {
    final texto = stripHtml(artigo.summaryRaw ?? artigo.content ?? '').trim();
    final resumo = artigo.summaryLlm?.trim();
    final url = artigo.url;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Foto(url: artigo.imageUrl, altura: largo ? 220 : 170),
        const SizedBox(height: 12),
        Semantics(header: true, child: Text(artigo.title, style: PixelTexto.titulo(largo ? 34 : 30).copyWith(height: 1))),
        const SizedBox(height: 6),
        Text(legenda, style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
        if (texto.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(texto, style: PixelTexto.corpo(tamanho: 17, peso: 500, altura: 25 / 17)),
        ],
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Resumo do BMO', style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: PixelCores.amareloTexto)),
              const SizedBox(height: 3),
              if (resumo != null && resumo.isNotEmpty)
                Text(stripHtml(resumo), style: PixelTexto.corpo(tamanho: 16, altura: 23 / 16))
              else if (resumindo)
                Text('Resumindo...', style: PixelTexto.corpo(tamanho: 16, cor: PixelCores.lilas))
              else
                Padding(padding: const EdgeInsets.only(top: 6), child: PixelBotao(rotulo: 'Resumir para mim', aoTocar: aoResumir)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PixelBotao(rotulo: artigo.isStarred ? 'Desfavoritar' : 'Favoritar', icone: PixelIcones.coracao, aoTocar: aoFavoritar),
            PixelBotao(
              rotulo: 'Abrir original',
              tipo: PixelBotaoTipo.principal,
              aoTocar: (url == null || url.isEmpty) ? null : () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
            PixelBotao(rotulo: 'Ler completo', aoTocar: aoLerCompleto),
          ],
        ),
      ],
    );
  }
}
