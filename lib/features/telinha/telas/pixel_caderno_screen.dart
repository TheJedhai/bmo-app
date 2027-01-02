import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../cadernos/data/caderno.dart';
import '../../cadernos/data/caderno_client.dart';
import '../../cadernos/data/caderno_providers.dart';
import '../telinha_colors.dart';
import '../widgets/pixel_kit.dart';

/// Caderno de pesquisa no estilo Pixel (pedido de 31/12/2026).
///
/// O caderno pesquisa um tema sozinho, noite após noite: levanta ideias,
/// investiga cada uma com cinco perguntas e dá um parecer. A tela mostra o
/// que as últimas noites fizeram, as ideias prontas para decidir (com o
/// parecer inteiro e os botões), as que estão em investigação, as novas e
/// as já decididas. Tocar numa ideia abre a ficha com as fontes.
class PixelCadernoScreen extends ConsumerStatefulWidget {
  const PixelCadernoScreen({super.key});

  @override
  ConsumerState<PixelCadernoScreen> createState() => _PixelCadernoScreenState();
}

class _PixelCadernoScreenState extends ConsumerState<PixelCadernoScreen> {
  int? _escolhido;

  @override
  Widget build(BuildContext context) {
    final cadernosAsync = ref.watch(cadernosProvider);
    final cadernos = cadernosAsync.valueOrNull ?? const <Caderno>[];
    final prontas = ref.watch(ideiasProntasProvider);
    final sub = cadernosAsync.isLoading && cadernos.isEmpty
        ? null
        : prontas == 0
            ? 'Nenhuma ideia esperando você'
            : prontas == 1
                ? '1 ideia para decidir'
                : '$prontas ideias para decidir';

    Caderno? atual;
    for (final c in cadernos) {
      if (c.id == _escolhido) atual = c;
    }
    atual ??= cadernos.isEmpty ? null : cadernos.first;

    final cabecalho = PixelCabecalho(titulo: 'Caderno', sub: sub, desenho: kDesenhoCaderno);

    final List<Widget> ideias = cadernosAsync.when<List<Widget>>(
      loading: () => const [PixelAviso('Abrindo o caderno...')],
      error: (e, _) => [PixelAviso('Não consegui abrir o caderno.', acao: () => recarregarCaderno(ref))],
      data: (lista) {
        if (lista.isEmpty) {
          return const [
            PixelAviso(
              'Ainda não tem caderno. Peça ao BMO no chat, por exemplo: '
              '"cria um caderno para pesquisar ideias de renda extra".',
            ),
          ];
        }
        final c = atual!;
        return [
          if (lista.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final x in lista)
                    PixelFicha(
                      rotulo: x.prontas > 0 ? '${x.nome} · ${x.prontas}' : x.nome,
                      ligada: x.id == c.id,
                      aoTocar: () => setState(() => _escolhido = x.id),
                    ),
                ],
              ),
            ),
          _TemaDoCaderno(caderno: c),
          _IdeiasDoCaderno(caderno: c),
        ];
      },
    );

    const noites = _UltimasNoites();

    Future<void> atualizar() async {
      recarregarCaderno(ref);
      await ref.read(cadernosProvider.future).catchError((_) => const <Caderno>[]);
    }

    if (pixelLargo(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: RefreshIndicator(
                  onRefresh: atualizar,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(40, 14, 40, 30),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: ideias),
                          ),
                          const SizedBox(width: 28),
                          const Expanded(flex: 2, child: noites),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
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
            onRefresh: atualizar,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              // As ideias para decidir vêm antes das noites, à vista sem rolar.
              children: [...ideias, noites],
            ),
          ),
        ),
      ],
    );
  }
}

/// Caderno de espiral para o topo da tela (letras de [kKitPalette]).
const kDesenhoCaderno = [
  '..l.l.l.l.l.l..',
  '.cncncncncncnc.',
  '.cwwwwwwwwwwwc.',
  '.cwrrrrrrrrwwc.',
  '.cwwwwwwwwwwwc.',
  '.cwrrrrrrrwwwc.',
  '.cwwwwwwwwwwwc.',
  '.cwrrrrrrrrwwc.',
  '.cwwwwwwwwwwwc.',
  '.cwrrrrrwwwyyc.',
  '.cwwwwwwwwwyyc.',
  '.ccccccccccccc.',
];

// ------------------------------------------------------------------
// Peças comuns
// ------------------------------------------------------------------

/// Título de grupo em versalete lilás, como nos Hábitos.
class _Grupo extends StatelessWidget {
  const _Grupo({required this.titulo, required this.filhos, this.contagem});

  final String titulo;
  final int? contagem;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              contagem == null ? titulo.toUpperCase() : '${titulo.toUpperCase()} · $contagem',
              style: PixelTexto.corpo(tamanho: 12.5, peso: 800, cor: PixelCores.lilas),
            ),
          ),
          const SizedBox(height: 6),
          for (final f in filhos) Padding(padding: const EdgeInsets.only(bottom: 8), child: f),
        ],
      ),
    );
  }
}

/// Caixa arredondada das linhas e cartões.
class _Caixa extends StatelessWidget {
  const _Caixa({required this.child, this.aoTocar, this.destaque = false, this.contorno = false, this.rotulo});

  final Widget child;
  final VoidCallback? aoTocar;
  final bool destaque;

  /// Só a borda, sem fundo: os botões de dentro (cor de caixa) aparecem.
  final bool contorno;
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: aoTocar != null,
      label: rotulo,
      child: Material(
        color: contorno
            ? Colors.transparent
            : destaque
                ? PixelCores.destaque
                : PixelCores.fundoItem,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: contorno ? const BorderSide(color: PixelCores.roxo, width: 2) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoTocar,
          child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), child: child),
        ),
      ),
    );
  }
}

/// Primeira letra maiúscula («a noite passada» → «A noite passada»).
String _maiuscula(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _plural(int n, String um, String varios) => n == 1 ? '1 $um' : '$n $varios';

/// Bolinhas da ficha: amarela respondida, lilás não encontrada, vazia em aberto.
class _BolinhasFicha extends StatelessWidget {
  const _BolinhasFicha({required this.ficha});

  final ResumoFicha ficha;

  @override
  Widget build(BuildContext context) {
    final cores = [
      for (var i = 0; i < ficha.respondidas; i++) PixelCores.amarelo,
      for (var i = 0; i < ficha.naoEncontradas; i++) PixelCores.lilas,
      for (var i = 0; i < ficha.emAberto; i++) null,
    ];
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final cor in cores)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cor ?? Colors.transparent,
                border: cor == null ? Border.all(color: PixelCores.roxo, width: 1.6) : null,
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Noites
// ------------------------------------------------------------------

class _UltimasNoites extends ConsumerStatefulWidget {
  const _UltimasNoites();

  @override
  ConsumerState<_UltimasNoites> createState() => _UltimasNoitesState();
}

class _UltimasNoitesState extends ConsumerState<_UltimasNoites> {
  final _abertas = <DateTime>{};

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(noitesDoCadernoProvider);
    final filhos = async.when<List<Widget>>(
      loading: () => const [PixelAviso('Lendo as noites...')],
      error: (e, _) => [
        PixelAviso('Não consegui ler as noites.', acao: () => ref.invalidate(noitesDoCadernoProvider)),
      ],
      data: (lista) {
        if (lista.isEmpty) {
          return const [
            PixelAviso('Nenhuma noite de pesquisa nos últimos 7 dias. O caderno roda de madrugada, quando está tudo quieto.'),
          ];
        }
        return [
          for (var i = 0; i < lista.length; i++)
            _CartaoNoite(
              noite: lista[i],
              aberta: i == 0 || _abertas.contains(lista[i].noite),
              aoTocar: i == 0
                  ? null
                  : () => setState(() {
                        final d = lista[i].noite;
                        if (!_abertas.remove(d)) _abertas.add(d);
                      }),
            ),
        ];
      },
    );
    return _Grupo(titulo: 'Últimas noites', filhos: filhos);
  }
}

class _CartaoNoite extends StatelessWidget {
  const _CartaoNoite({required this.noite, required this.aberta, this.aoTocar});

  final NoiteCaderno noite;
  final bool aberta;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final marca = switch (noite.estado) {
      EstadoNoite.emAndamento => 'pesquisando agora',
      EstadoNoite.interrompida => 'parou no meio',
      EstadoNoite.terminada => null,
    };
    final detalhes = [
      _plural(noite.passos, 'passo', 'passos'),
      _plural(noite.buscas, 'busca', 'buscas'),
      ?noite.motivoFim,
    ].join(' · ');
    return _Caixa(
      aoTocar: aoTocar,
      destaque: aoTocar == null,
      rotulo: '${noite.quandoFalado}. ${aberta ? noite.resumo : ''}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_maiuscula(noite.quandoFalado),
                    style: PixelTexto.corpo(tamanho: 15, peso: 800, cor: PixelCores.amareloTexto)),
              ),
              if (marca != null)
                Text(marca, style: PixelTexto.corpo(tamanho: 13, peso: 700, cor: PixelCores.verde)),
            ],
          ),
          if (aberta) ...[
            const SizedBox(height: 6),
            Text(noite.resumo, style: PixelTexto.corpo(tamanho: 15.5, peso: 600, altura: 1.35)),
            const SizedBox(height: 8),
            Text(detalhes, style: PixelTexto.corpo(tamanho: 13, peso: 500, cor: PixelCores.lilas)),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(noite.resumo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Ideias
// ------------------------------------------------------------------

class _TemaDoCaderno extends StatelessWidget {
  const _TemaDoCaderno({required this.caderno});

  final Caderno caderno;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: Text(caderno.nome, style: PixelTexto.titulo(28))),
              if (!caderno.ativo) ...[
                const SizedBox(width: 10),
                Text('pausado', style: PixelTexto.corpo(tamanho: 13, peso: 700, cor: PixelCores.perigo)),
              ],
            ],
          ),
          Text(caderno.tema, style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
        ],
      ),
    );
  }
}

class _IdeiasDoCaderno extends ConsumerStatefulWidget {
  const _IdeiasDoCaderno({required this.caderno});

  final Caderno caderno;

  @override
  ConsumerState<_IdeiasDoCaderno> createState() => _IdeiasDoCadernoState();
}

class _IdeiasDoCadernoState extends ConsumerState<_IdeiasDoCaderno> {
  bool _decididasAbertas = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(ideiasDoCadernoProvider(widget.caderno.id));
    return async.when(
      loading: () => const PixelAviso('Lendo as ideias...'),
      error: (e, _) => PixelAviso(
        'Não consegui ler as ideias.',
        acao: () => ref.invalidate(ideiasDoCadernoProvider(widget.caderno.id)),
      ),
      data: (lista) {
        List<IdeiaCaderno> de(EstadoIdeia e) => lista.where((i) => i.estado == e).toList();
        final prontas = de(EstadoIdeia.pronta);
        final investigando = de(EstadoIdeia.investigando);
        final novas = de(EstadoIdeia.nova);
        final decididas = [...de(EstadoIdeia.aceita), ...de(EstadoIdeia.descartada)]
          ..sort((a, b) => (b.decididaEm ?? DateTime(0)).compareTo(a.decididaEm ?? DateTime(0)));
        if (lista.isEmpty) {
          return const PixelAviso('Nenhuma ideia ainda. Na próxima noite o caderno começa a levantar.');
        }
        final aceitas = decididas.where((i) => i.estado == EstadoIdeia.aceita).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (prontas.isNotEmpty)
              _Grupo(
                titulo: 'Prontas para decidir',
                contagem: prontas.length,
                filhos: [for (final i in prontas) _CartaoPronta(ideia: i)],
              ),
            if (investigando.isNotEmpty)
              _Grupo(
                titulo: 'Em investigação',
                contagem: investigando.length,
                filhos: [for (final i in investigando) _LinhaIdeia(ideia: i)],
              ),
            if (novas.isNotEmpty)
              _Grupo(
                titulo: 'Novas',
                contagem: novas.length,
                filhos: [for (final i in novas) _LinhaIdeia(ideia: i)],
              ),
            if (decididas.isNotEmpty)
              _Grupo(
                titulo: 'Decididas',
                filhos: [
                  _Caixa(
                    aoTocar: () => setState(() => _decididasAbertas = !_decididasAbertas),
                    rotulo: _decididasAbertas ? 'Esconder as decididas' : 'Mostrar as decididas',
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_plural(aceitas, 'aceita', 'aceitas')} · '
                            '${_plural(decididas.length - aceitas, 'descartada', 'descartadas')}',
                            style: PixelTexto.corpo(tamanho: 15),
                          ),
                        ),
                        Text(_decididasAbertas ? 'esconder' : 'ver',
                            style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
                      ],
                    ),
                  ),
                  if (_decididasAbertas) for (final i in decididas) _LinhaIdeia(ideia: i),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Uma linha de rótulo e texto do parecer («Por quê», «Riscos»...).
class _Campo extends StatelessWidget {
  const _Campo(this.rotulo, this.texto);

  final String rotulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo.toUpperCase(), style: PixelTexto.corpo(tamanho: 11.5, peso: 800, cor: PixelCores.lilas)),
          const SizedBox(height: 2),
          Text(texto, style: PixelTexto.corpo(tamanho: 15, peso: 500, altura: 1.35)),
        ],
      ),
    );
  }
}

List<Widget> _camposDoParecer(IdeiaCaderno i) => [
      if (i.parecerMotivo != null) _Campo('Por quê', i.parecerMotivo!),
      if (i.parecerRiscos.isNotEmpty) _Campo('Riscos', i.parecerRiscos.join(' ')),
      if (i.parecerMenorTeste != null) _Campo('Menor teste', i.parecerMenorTeste!),
      if (i.parecerPrevisao != null) _Campo('Ganho', i.parecerPrevisao!),
    ];

class _CartaoPronta extends ConsumerWidget {
  const _CartaoPronta({required this.ideia});

  final IdeiaCaderno ideia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Caixa(
      contorno: true,
      aoTocar: () => abrirIdeia(context, ideia),
      rotulo: 'Ideia pronta: ${ideia.titulo}. Toque para ver a ficha.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ideia.titulo, style: PixelTexto.corpo(tamanho: 17.5, peso: 800)),
          const SizedBox(height: 4),
          Text(ideia.resumo, style: PixelTexto.corpo(tamanho: 15, peso: 500, cor: PixelCores.lilas, altura: 1.35)),
          ..._camposDoParecer(ideia),
          const SizedBox(height: 12),
          _BotoesDecisao(ideia: ideia),
        ],
      ),
    );
  }
}

class _LinhaIdeia extends StatelessWidget {
  const _LinhaIdeia({required this.ideia});

  final IdeiaCaderno ideia;

  String get _descricao => switch (ideia.estado) {
        EstadoIdeia.investigando =>
          '${ideia.ficha.resolvidas} de ${ideia.ficha.total == 0 ? 5 : ideia.ficha.total} perguntas resolvidas',
        EstadoIdeia.nova => ideia.lugarOrigem == null ? 'esperando a vez' : 'achada em ${ideia.lugarOrigem}',
        EstadoIdeia.aceita => 'aceita',
        EstadoIdeia.descartada => ideia.motivo == null
            ? 'descartada'
            : ideia.motivoDoUsuario
                ? 'você descartou: ${ideia.motivo}'
                : 'ficou de fora: ${ideia.motivo}',
        EstadoIdeia.pronta => 'pronta para decidir',
      };

  @override
  Widget build(BuildContext context) {
    return _Caixa(
      aoTocar: () => abrirIdeia(context, ideia),
      rotulo: '${ideia.titulo}, $_descricao',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ideia.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 16)),
                const SizedBox(height: 2),
                Text(_descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PixelTexto.corpo(tamanho: 13.5, peso: 500, cor: PixelCores.lilas)),
              ],
            ),
          ),
          if (ideia.estado == EstadoIdeia.investigando) _BolinhasFicha(ficha: ideia.ficha),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Decisão
// ------------------------------------------------------------------

class _BotoesDecisao extends ConsumerStatefulWidget {
  const _BotoesDecisao({required this.ideia, this.depois});

  final IdeiaCaderno ideia;

  /// Chamado quando a decisão deu certo (a ficha fecha).
  final VoidCallback? depois;

  @override
  ConsumerState<_BotoesDecisao> createState() => _BotoesDecisaoState();
}

class _BotoesDecisaoState extends ConsumerState<_BotoesDecisao> {
  bool _enviando = false;

  Future<void> _decidir(DecisaoIdeia acao) async {
    String? motivo;
    if (acao == DecisaoIdeia.descartar) {
      motivo = await _perguntarMotivo(context, widget.ideia);
      if (motivo == null) return;
    }
    setState(() => _enviando = true);
    try {
      await decidirIdeia(ref, widget.ideia, acao, motivo: motivo);
      if (!mounted) return;
      pixelAvisoRapido(context, switch (acao) {
        DecisaoIdeia.aceitar => 'Ideia aceita.',
        DecisaoIdeia.descartar => 'Ideia descartada.',
        DecisaoIdeia.investigarMais => 'O caderno volta a investigar esta ideia nas próximas noites.',
        DecisaoIdeia.reabrir => 'Ideia reaberta para investigação.',
      });
      widget.depois?.call();
    } on CadernoApiException catch (e) {
      if (mounted) pixelAvisoRapido(context, e.message);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui registrar agora.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    VoidCallback? se(DecisaoIdeia a) => _enviando ? null : () => _decidir(a);
    final botoes = switch (widget.ideia.estado) {
      EstadoIdeia.pronta => [
          PixelBotao(rotulo: 'Aceitar', tipo: PixelBotaoTipo.principal, icone: PixelIcones.tique, aoTocar: se(DecisaoIdeia.aceitar)),
          PixelBotao(rotulo: 'Investigar mais', aoTocar: se(DecisaoIdeia.investigarMais)),
          PixelBotao(rotulo: 'Descartar', tipo: PixelBotaoTipo.perigo, aoTocar: se(DecisaoIdeia.descartar)),
        ],
      EstadoIdeia.nova => [
          PixelBotao(rotulo: 'Investigar primeiro', aoTocar: se(DecisaoIdeia.investigarMais)),
          PixelBotao(rotulo: 'Descartar', tipo: PixelBotaoTipo.perigo, aoTocar: se(DecisaoIdeia.descartar)),
        ],
      EstadoIdeia.investigando => [
          PixelBotao(rotulo: 'Descartar', tipo: PixelBotaoTipo.perigo, aoTocar: se(DecisaoIdeia.descartar)),
        ],
      EstadoIdeia.descartada => [
          PixelBotao(rotulo: 'Reabrir', aoTocar: se(DecisaoIdeia.reabrir)),
        ],
      EstadoIdeia.aceita => <Widget>[],
    };
    return Wrap(spacing: 8, runSpacing: 8, children: botoes);
  }
}

/// Pede o motivo do descarte. O servidor guarda as palavras do usuário como
/// estão e o caderno evita ideias parecidas nas próximas noites.
Future<String?> _perguntarMotivo(BuildContext context, IdeiaCaderno ideia) {
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _DialogoMotivo(ideia: ideia),
  );
}

class _DialogoMotivo extends StatefulWidget {
  const _DialogoMotivo({required this.ideia});

  final IdeiaCaderno ideia;

  @override
  State<_DialogoMotivo> createState() => _DialogoMotivoState();
}

class _DialogoMotivoState extends State<_DialogoMotivo> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  void _enviar() {
    final texto = _motivo.text.trim();
    if (texto.isEmpty) {
      pixelAvisoRapido(context, 'Escreva o motivo, com as suas palavras.');
      return;
    }
    Navigator.of(context).pop(texto);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: TelinhaColors.tela,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: PixelCores.roxo, width: 2),
      ),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Por que descartar?', style: PixelTexto.titulo(30)),
              const SizedBox(height: 4),
              Text(widget.ideia.titulo, style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(12)),
                child: TextField(
                  controller: _motivo,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 400,
                  style: PixelTexto.corpo(tamanho: 16),
                  cursorColor: PixelCores.amareloTexto,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    counterText: '',
                    border: InputBorder.none,
                    hintText: 'Ex.: dá trabalho demais para o que paga',
                    hintStyle: PixelTexto.corpo(tamanho: 16, peso: 500, cor: PixelCores.lilas),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text('O caderno usa o motivo para não trazer ideias parecidas.',
                  style: PixelTexto.corpo(tamanho: 13, peso: 500, cor: PixelCores.lilas)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PixelBotao(rotulo: 'Cancelar', tipo: PixelBotaoTipo.solto, aoTocar: () => Navigator.of(context).pop()),
                  const SizedBox(width: 8),
                  PixelBotao(rotulo: 'Descartar', tipo: PixelBotaoTipo.perigo, aoTocar: _enviar),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Ficha da ideia
// ------------------------------------------------------------------

/// Abre a ficha inteira da ideia: parecer, perguntas, respostas e fontes.
Future<void> abrirIdeia(BuildContext context, IdeiaCaderno ideia) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TelinhaColors.tela,
    constraints: const BoxConstraints(maxWidth: 720),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (_) => FractionallySizedBox(heightFactor: .88, child: _FichaDaIdeia(ideia: ideia)),
  );
}

class _FichaDaIdeia extends ConsumerWidget {
  const _FichaDaIdeia({required this.ideia});

  final IdeiaCaderno ideia;

  static const _estado = {
    EstadoIdeia.pronta: 'pronta para decidir',
    EstadoIdeia.investigando: 'em investigação',
    EstadoIdeia.nova: 'nova',
    EstadoIdeia.aceita: 'aceita',
    EstadoIdeia.descartada: 'descartada',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ideiaCompletaProvider((caderno: ideia.cadernoId, ideia: ideia.id)));
    final i = async.valueOrNull ?? ideia;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Text(_estado[i.estado]!.toUpperCase(), style: PixelTexto.corpo(tamanho: 12.5, peso: 800, cor: PixelCores.lilas)),
        const SizedBox(height: 4),
        Text(i.titulo, style: PixelTexto.titulo(30)),
        const SizedBox(height: 6),
        Text(i.resumo, style: PixelTexto.corpo(tamanho: 15.5, peso: 500, altura: 1.4)),
        if (i.origemUrl.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: PixelBotao(
              rotulo: 'Onde achou: ${i.lugarOrigem ?? Uri.tryParse(i.origemUrl)?.host ?? 'site'}',
              tipo: PixelBotaoTipo.solto,
              altura: 36,
              aoTocar: () => _abrirLink(i.origemUrl),
            ),
          ),
        if (i.estado == EstadoIdeia.descartada && i.motivo != null)
          _Campo(i.motivoDoUsuario ? 'Você descartou porque' : 'Ficou de fora porque', i.motivo!),
        ..._camposDoParecer(i),
        const SizedBox(height: 14),
        _BotoesDecisao(ideia: i, depois: () => Navigator.of(context).maybePop()),
        const SizedBox(height: 8),
        _Grupo(
          titulo: 'Ficha',
          filhos: async.when(
            loading: () => const [PixelAviso('Lendo a ficha...')],
            error: (e, _) => [
              PixelAviso(
                'Não consegui ler a ficha.',
                acao: () => ref.invalidate(ideiaCompletaProvider((caderno: ideia.cadernoId, ideia: ideia.id))),
              ),
            ],
            data: (completa) => completa.perguntas.isEmpty
                ? const [PixelAviso('A ficha ainda não começou.')]
                : [for (final p in completa.perguntas) _Pergunta(pergunta: p)],
          ),
        ),
      ],
    );
  }
}

class _Pergunta extends StatelessWidget {
  const _Pergunta({required this.pergunta});

  final PerguntaFicha pergunta;

  @override
  Widget build(BuildContext context) {
    final (marca, cor) = switch (pergunta.estado) {
      EstadoPergunta.respondida => ('respondida', PixelCores.verde),
      EstadoPergunta.naoEncontrada => ('não encontrada', PixelCores.lilas),
      EstadoPergunta.emAberto => ('em aberto', PixelCores.amareloTexto),
    };
    final fontes = <String, String>{};
    for (final n in pergunta.anotacoes) {
      if (n.url.isEmpty) continue;
      fontes.putIfAbsent(n.site ?? Uri.tryParse(n.url)?.host ?? n.url, () => n.url);
    }
    return _Caixa(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(pergunta.enunciado, style: PixelTexto.corpo(tamanho: 15.5, peso: 800))),
              const SizedBox(width: 8),
              Text(marca, style: PixelTexto.corpo(tamanho: 13, peso: 700, cor: cor)),
            ],
          ),
          if (pergunta.resposta != null) ...[
            const SizedBox(height: 4),
            Text(pergunta.resposta!, style: PixelTexto.corpo(tamanho: 15, peso: 500, altura: 1.35)),
          ],
          if (fontes.isNotEmpty)
            Wrap(
              spacing: 4,
              children: [
                for (final f in fontes.entries)
                  PixelBotao(rotulo: f.key, tipo: PixelBotaoTipo.solto, altura: 34, aoTocar: () => _abrirLink(f.value)),
              ],
            ),
        ],
      ),
    );
  }
}

void _abrirLink(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) return;
  launchUrl(uri, mode: LaunchMode.externalApplication);
}
