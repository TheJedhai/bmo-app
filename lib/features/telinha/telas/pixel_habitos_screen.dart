import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../habits/data/habito.dart';
import '../../habits/data/habitos_client.dart';
import '../../habits/data/habitos_providers.dart';
import '../pixel/pixel_grid.dart';
import '../pixel/sprites.dart';
import '../telinha_colors.dart';
import '../widgets/pixel_kit.dart';

/// Hábitos no estilo Pixel (pedido de 28/12/2026).
///
/// Coisas para fazer todo dia, algumas mais de uma vez. Um toque marca +1;
/// segurar (ou os três pontinhos) abre desfazer, pular, editar e a ordem.
/// Os 4 primeiros hábitos de hoje são as flores do jardim.
///
/// Ideias dos melhores apps de hábito: toque único com contador (Streaks),
/// pular sem quebrar a sequência (Way of Life), grupos por período do dia
/// (Habitify) e nada de castigo pelo que faltou (Finch).
class PixelHabitosScreen extends ConsumerWidget {
  const PixelHabitosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(habitosHojeProvider);
    final todos = async.valueOrNull ?? const <Habito>[];
    final hoje = todos.where((h) => h.scheduled).toList();
    final feitos = hoje.where((h) => h.done).length;
    final sub = hoje.isEmpty
        ? 'Nenhum hábito para hoje'
        : feitos == hoje.length
            ? 'Todos feitos hoje'
            : '$feitos de ${hoje.length} feitos hoje';

    final novo = PixelBotao(
      rotulo: 'Novo hábito',
      icone: PixelIcones.mais,
      tipo: PixelBotaoTipo.principal,
      aoTocar: () => abrirFormularioHabito(context),
    );

    final corpo = async.when<List<Widget>>(
      loading: () => const [PixelAviso('Carregando os hábitos...')],
      error: (e, _) => [
        PixelAviso('Não consegui carregar os hábitos.', acao: () => ref.invalidate(habitosHojeProvider)),
      ],
      data: (lista) {
        if (lista.isEmpty) {
          return const [
            PixelAviso('Ainda não tem hábito. Crie o primeiro, por exemplo "Beber água", 8 vezes por dia.'),
          ];
        }
        final flor = ordemDasFlores(lista);
        final secoes = <Widget>[];
        // Ordem da prévia aprovada: manhã, qualquer hora, tarde e noite.
        const ordem = [PeriodoHabito.manha, PeriodoHabito.qualquer, PeriodoHabito.tarde, PeriodoHabito.noite];
        for (final p in ordem) {
          final doPeriodo = lista.where((h) => h.scheduled && h.period == p).toList();
          if (doPeriodo.isEmpty) continue;
          secoes.add(_Grupo(
            titulo: kNomesPeriodo[p]!,
            filhos: [for (final h in doPeriodo) CartaoHabito(habito: h, flor: flor[h.id])],
          ));
        }
        final foraDeHoje = lista.where((h) => !h.scheduled).toList();
        if (foraDeHoje.isNotEmpty) {
          secoes.add(_Grupo(
            titulo: 'Hoje não',
            filhos: [for (final h in foraDeHoje) CartaoHabito(habito: h, flor: null)],
          ));
        }
        return secoes;
      },
    );

    final dica = Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Text(
        'Um toque marca mais uma vez. Segure ou use os três pontinhos para desfazer, pular, editar ou mudar a ordem. '
        'Os 4 primeiros de hoje são as flores do jardim.',
        style: PixelTexto.corpo(tamanho: 13.5, peso: 500, cor: PixelCores.lilas),
      ),
    );

    final cabecalho = PixelCabecalho(titulo: 'Hábitos', sub: sub, desenho: kDesenhoGirassol);

    if (pixelLargo(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(40, 14, 40, 30),
                  children: [
                    Row(children: [novo, const Spacer()]),
                    const SizedBox(height: 16),
                    const _Semana(),
                    const SizedBox(height: 10),
                    ...corpo,
                    dica,
                  ],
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              const _Semana(),
              const SizedBox(height: 6),
              ...corpo,
              dica,
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: novo,
        ),
      ],
    );
  }
}

/// Girassol de vaso para o topo da tela (letras de [kKitPalette]).
const kDesenhoGirassol = [
  '..y.y.y..',
  '.yyyyyyy.',
  'yyymmmyyy',
  '.ymmmmmy.',
  'yymmmmmyy',
  '.ymmmmmy.',
  'yyymmmyyy',
  '.yyyyyyy.',
  '..y.y.y..',
  '....v....',
  '.vv.v....',
  '..vvv.vv.',
  '....vvv..',
  '.ccccccc.',
  '..mmmmm..',
  '..ccccc..',
];

/// Qual flor cada hábito de hoje é no jardim: os 4 primeiros que valem hoje,
/// na ordem da lista (tulipa, girassol, pompom, cacto).
Map<int, String> ordemDasFlores(List<Habito> todos) {
  final out = <int, String>{};
  var i = 0;
  for (final h in todos) {
    if (!h.scheduled) continue;
    if (i >= kOrdemFlores.length) break;
    out[h.id] = kOrdemFlores[i++];
  }
  return out;
}

// ------------------------------------------------------------------
// Peças que a Home também usa
// ------------------------------------------------------------------

/// A flor do hábito pequenininha, no estado de hoje. Sem flor (5º hábito em
/// diante), um pontinho no lugar.
class FlorMini extends StatelessWidget {
  const FlorMini({super.key, required this.flor, required this.estado, this.cell = 2});

  final String? flor;
  final EstadoFlor estado;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final nome = flor;
    if (nome == null) {
      return SizedBox(
        width: 9 * cell,
        height: 15 * cell,
        child: Center(
          child: Container(
            width: 4 * cell,
            height: 4 * cell,
            decoration: BoxDecoration(
              color: estado == EstadoFlor.broto ? Colors.transparent : PixelCores.amarelo,
              border: Border.all(color: PixelCores.roxo, width: 2),
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    final sufixo = switch (estado) {
      EstadoFlor.aberta => '',
      EstadoFlor.meio => 'M',
      EstadoFlor.broto => 'B',
    };
    final sp = kFlores['$nome$sufixo']!;
    final w = sp.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    final grade = PixelGrid(w, sp.length)..stamp(sp, 0, 0);
    return ExcludeSemantics(
      child: SizedBox(
        width: w * cell,
        height: sp.length * cell,
        child: CustomPaint(painter: PixelGridPainter(grid: grade, palette: kScenePalette, version: 0)),
      ),
    );
  }
}

/// Bolinhas do contador (●●●○○ para 3 de 5). Até 8; acima disso, só o número.
class BolinhasHabito extends StatelessWidget {
  const BolinhasHabito({super.key, required this.feitas, required this.total, this.tamanho = 8});

  final int feitas;
  final int total;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    if (total <= 1 || total > 8) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < total; k++)
            Container(
              width: tamanho,
              height: tamanho,
              margin: EdgeInsets.only(right: tamanho * .45),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k < feitas ? PixelCores.amarelo : Colors.transparent,
                border: k < feitas ? null : Border.all(color: PixelCores.roxo, width: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}

/// Texto curto do estado à direita da linha.
String estadoCurto(Habito h) {
  if (h.skipped) return 'pulado';
  if (h.timesPerDay > 1) return '${h.count}/${h.timesPerDay}';
  if (h.done) return 'feito';
  return switch (h.period) {
    PeriodoHabito.manha => 'manhã',
    PeriodoHabito.tarde => 'tarde',
    PeriodoHabito.noite => 'noite',
    PeriodoHabito.qualquer => '',
  };
}

String _descricao(Habito h) {
  if (!h.scheduled) return 'hoje não';
  if (h.skipped) return 'pulado hoje, a sequência continua';
  if (h.streak <= 0) return h.timesPerDay > 1 ? '${h.timesPerDay} vezes por dia' : 'começando';
  return 'sequência: ${h.streak} ${h.streak == 1 ? 'dia' : 'dias'}';
}

/// Marca +1 com aviso de erro. Devolve o hábito novo (ou nulo se falhou).
Future<Habito?> marcarHabito(BuildContext context, WidgetRef ref, Habito h) async {
  try {
    return await ref.read(habitosHojeProvider.notifier).marcar(h.id);
  } on HabitosApiException catch (e) {
    if (context.mounted) pixelAvisoRapido(context, e.message);
  } catch (_) {
    if (context.mounted) pixelAvisoRapido(context, 'Não consegui marcar agora.');
  }
  return null;
}

/// Menu do hábito: desfazer, pular, editar e mudar a ordem.
Future<void> abrirMenuHabito(BuildContext context, WidgetRef ref, Habito h) async {
  final escolha = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: PixelCores.fundoItem,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) {
      Widget item(String id, String rotulo, {bool perigo = false}) => ListTile(
            title: Text(rotulo, style: PixelTexto.corpo(tamanho: 16, cor: perigo ? PixelCores.perigo : PixelCores.creme)),
            onTap: () => Navigator.of(ctx).pop(id),
          );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(h.title, style: PixelTexto.titulo(26)),
            ),
            if (h.count > 0) item('desfazer', h.timesPerDay > 1 ? 'Desfazer uma vez' : 'Desfazer'),
            if (h.scheduled) item(h.skipped ? 'voltar' : 'pular', h.skipped ? 'Voltar a valer hoje' : 'Pular hoje'),
            item('editar', 'Editar'),
            item('subir', 'Subir na lista'),
            item('descer', 'Descer na lista'),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
  if (escolha == null || !context.mounted) return;
  final n = ref.read(habitosHojeProvider.notifier);
  try {
    switch (escolha) {
      case 'desfazer':
        await n.desmarcar(h.id);
      case 'pular':
        await n.pular(h.id);
      case 'voltar':
        await n.pular(h.id, pulado: false);
      case 'editar':
        await abrirFormularioHabito(context, habito: h);
      case 'subir':
      case 'descer':
        final ids = [for (final x in ref.read(habitosHojeProvider).valueOrNull ?? const <Habito>[]) x.id];
        final i = ids.indexOf(h.id);
        final j = escolha == 'subir' ? i - 1 : i + 1;
        if (i < 0 || j < 0 || j >= ids.length) return;
        ids[i] = ids[j];
        ids[j] = h.id;
        await n.reordenar(ids);
    }
  } on HabitosApiException catch (e) {
    if (context.mounted) pixelAvisoRapido(context, e.message);
  } catch (_) {
    if (context.mounted) pixelAvisoRapido(context, 'Não consegui fazer isso agora.');
  }
}

/// Cartão de um hábito na tela Hábitos.
class CartaoHabito extends ConsumerWidget {
  const CartaoHabito({super.key, required this.habito, required this.flor});

  final Habito habito;
  final String? flor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = habito;
    final apagado = !h.scheduled;
    return Opacity(
      opacity: apagado ? .6 : 1,
      child: Semantics(
        button: true,
        label: '${h.title}, ${h.timesPerDay > 1 ? '${h.count} de ${h.timesPerDay}' : (h.done ? 'feito' : 'não feito')}',
        child: Material(
          color: PixelCores.fundoItem,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: h.done ? null : () => marcarHabito(context, ref, h),
            onLongPress: () => abrirMenuHabito(context, ref, h),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                children: [
                  FlorMini(flor: flor, estado: h.flor),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 16.5)),
                        const SizedBox(height: 2),
                        Text(_descricao(h), style: PixelTexto.corpo(tamanho: 13.5, peso: 500, cor: PixelCores.lilas)),
                      ],
                    ),
                  ),
                  if (h.timesPerDay > 1) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        BolinhasHabito(feitas: h.count, total: h.timesPerDay, tamanho: 8),
                        const SizedBox(height: 4),
                        Text('${h.count}/${h.timesPerDay}', style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
                      ],
                    ),
                    const SizedBox(width: 8),
                  ],
                  _Marca(habito: h),
                  IconButton(
                    tooltip: 'Mais',
                    onPressed: () => abrirMenuHabito(context, ref, h),
                    icon: const PixelIcone(PixelIcones.pontos, cor: PixelCores.lilas, cell: 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Caixinha da direita: tique quando feito, "+" quando é de várias vezes.
class _Marca extends StatelessWidget {
  const _Marca({required this.habito});

  final Habito habito;

  @override
  Widget build(BuildContext context) {
    final h = habito;
    final feito = h.done;
    return ExcludeSemantics(
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: feito ? PixelCores.verde : (h.timesPerDay > 1 ? PixelCores.verde : Colors.transparent),
          borderRadius: BorderRadius.circular(7),
          border: feito || h.timesPerDay > 1 ? null : Border.all(color: PixelCores.roxo, width: 2),
        ),
        child: Center(
          child: feito
              ? const PixelIcone(PixelIcones.tique, cor: PixelCores.tinta, cell: 2)
              : h.timesPerDay > 1
                  ? const PixelIcone(PixelIcones.mais, cor: PixelCores.tinta, cell: 1.4)
                  : null,
        ),
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.titulo, required this.filhos});

  final String titulo;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(titulo.toUpperCase(),
                style: PixelTexto.corpo(tamanho: 12.5, peso: 800, cor: PixelCores.lilas)),
          ),
          const SizedBox(height: 6),
          for (final f in filhos) Padding(padding: const EdgeInsets.only(bottom: 8), child: f),
        ],
      ),
    );
  }
}

/// Os últimos 7 dias: uma florzinha por dia, aberta quando tudo foi feito.
class _Semana extends ConsumerWidget {
  const _Semana();

  static const _letras = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D']; // weekday 1..7

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dias = ref.watch(semanaHabitosProvider).valueOrNull ?? const <DiaHabitos>[];
    if (dias.isEmpty) return const SizedBox.shrink();
    final hoje = DateTime.now();
    return Semantics(
      label: 'Últimos 7 dias',
      child: Row(
        children: [
          for (final d in dias)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: d.dia.day == hoje.day && d.dia.month == hoje.month ? PixelCores.destaque : PixelCores.fundoItem,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(_letras[d.dia.weekday - 1], style: PixelTexto.corpo(tamanho: 13, peso: 700, cor: PixelCores.lilas)),
                    const SizedBox(height: 4),
                    if (d.valiam == 0)
                      SizedBox(height: 30, child: Center(child: Text('·', style: PixelTexto.corpo(cor: PixelCores.lilas))))
                    else
                      FlorMini(
                        flor: 'tulipa',
                        estado: d.progresso >= 1
                            ? EstadoFlor.aberta
                            : d.progresso > 0
                                ? EstadoFlor.meio
                                : EstadoFlor.broto,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Criar e editar
// ------------------------------------------------------------------

Future<void> abrirFormularioHabito(BuildContext context, {Habito? habito}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _FormularioHabito(habito: habito),
  );
}

class _FormularioHabito extends ConsumerStatefulWidget {
  const _FormularioHabito({this.habito});

  final Habito? habito;

  @override
  ConsumerState<_FormularioHabito> createState() => _FormularioHabitoState();
}

class _FormularioHabitoState extends ConsumerState<_FormularioHabito> {
  late final TextEditingController _nome;
  late int _vezes;
  late Set<int> _dias; // ISO 1..7
  late PeriodoHabito _periodo;
  late List<String> _lembretes;
  bool _salvando = false;

  // Ordem dos chips como no resto do app: domingo primeiro.
  static const _ordemDias = [7, 1, 2, 3, 4, 5, 6];
  static const _letraDia = {7: 'D', 1: 'S', 2: 'T', 3: 'Q', 4: 'Q', 5: 'S', 6: 'S'};
  static const _nomeDia = {7: 'domingo', 1: 'segunda', 2: 'terça', 3: 'quarta', 4: 'quinta', 5: 'sexta', 6: 'sábado'};

  @override
  void initState() {
    super.initState();
    final h = widget.habito;
    _nome = TextEditingController(text: h?.title ?? '');
    _vezes = h?.timesPerDay ?? 1;
    _dias = (h?.days ?? const [1, 2, 3, 4, 5, 6, 7]).toSet();
    _periodo = h?.period ?? PeriodoHabito.qualquer;
    _lembretes = [...?h?.reminderTimes];
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  String get _resumoDias {
    if (_dias.length == 7) return 'Todo dia';
    if (_dias.isEmpty) return 'Escolha pelo menos um dia';
    final util = {1, 2, 3, 4, 5};
    if (_dias.length == 5 && _dias.containsAll(util)) return 'Dias de semana';
    if (_dias.length == 2 && _dias.containsAll({6, 7})) return 'Fim de semana';
    return [for (final d in _ordemDias) if (_dias.contains(d)) _nomeDia[d]].join(', ');
  }

  /// Explica o que os horários fazem. Igual à regra do servidor: num hábito
  /// de várias vezes com menos horários que a meta, os lembretes se espalham
  /// do primeiro horário até as 21h e só saem se você estiver atrasado.
  String get _dicaLembretes {
    if (_lembretes.isEmpty) return 'Sem horário, o BMO não lembra deste hábito.';
    if (_vezes > 1 && _lembretes.length < _vezes) {
      return 'O BMO lembra $_vezes vezes, do primeiro horário até as 21h, '
          'e só quando você estiver atrasado no dia.';
    }
    if (_vezes > 1) return 'Só avisa se você estiver atrasado naquele horário.';
    return 'Só avisa se ainda faltar naquele horário.';
  }

  Future<void> _addLembrete() async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t == null) return;
    final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (!_lembretes.contains(s)) _lembretes = [..._lembretes, s]..sort();
    });
  }

  Future<void> _salvar() async {
    final nome = _nome.text.trim();
    if (nome.isEmpty) {
      pixelAvisoRapido(context, 'Dê um nome ao hábito');
      return;
    }
    if (_dias.isEmpty) {
      pixelAvisoRapido(context, 'Escolha pelo menos um dia');
      return;
    }
    final dados = DadosHabito(
      title: nome,
      timesPerDay: _vezes,
      days: _dias.length == 7 ? null : (_dias.toList()..sort()),
      period: _periodo,
      reminderTimes: _lembretes,
    );
    setState(() => _salvando = true);
    final n = ref.read(habitosHojeProvider.notifier);
    try {
      if (widget.habito == null) {
        await n.criar(dados);
      } else {
        await n.editar(widget.habito!.id, dados);
      }
      if (mounted) Navigator.of(context).pop();
    } on HabitosApiException catch (e) {
      if (mounted) pixelAvisoRapido(context, e.message);
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui salvar agora.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _apagar() async {
    final h = widget.habito;
    if (h == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Apagar o hábito?', style: PixelTexto.titulo()),
        content: Text('"${h.title}" e o histórico dele vão sumir.',
            style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas)),
        actions: [
          PixelBotao(rotulo: 'Cancelar', aoTocar: () => Navigator.of(ctx).pop(false)),
          PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(habitosHojeProvider.notifier).apagar(h.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui apagar agora.');
    }
  }

  Widget _rotulo(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t.toUpperCase(), style: PixelTexto.corpo(tamanho: 12.5, peso: 800, cor: PixelCores.lilas)),
      );

  Widget _redondo(String t, VoidCallback? acao) => Material(
        color: PixelCores.fundoItem,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: acao,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: Text(t, style: PixelTexto.corpo(tamanho: 20, peso: 800))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final editando = widget.habito != null;
    return Dialog(
      backgroundColor: TelinhaColors.tela,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: PixelCores.roxo, width: 2),
      ),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(editando ? 'Editar hábito' : 'Novo hábito', style: PixelTexto.titulo(32)),
              _rotulo('Nome'),
              Material(
                color: PixelCores.fundoItem,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: TextField(
                    controller: _nome,
                    autofocus: !editando,
                    maxLength: 120,
                    style: PixelTexto.corpo(tamanho: 17),
                    cursorColor: PixelCores.amareloTexto,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      counterText: '',
                      border: InputBorder.none,
                      hintText: 'Ex.: Beber água',
                      hintStyle: PixelTexto.corpo(tamanho: 17, peso: 500, cor: PixelCores.lilas),
                    ),
                  ),
                ),
              ),
              _rotulo('Vezes por dia'),
              Row(
                children: [
                  _redondo('–', _vezes > 1 ? () => setState(() => _vezes--) : null),
                  SizedBox(
                    width: 48,
                    child: Center(child: Text('$_vezes', style: PixelTexto.corpo(tamanho: 22, peso: 800))),
                  ),
                  _redondo('+', _vezes < 12 ? () => setState(() => _vezes++) : null),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _vezes == 1 ? 'a flor abre quando você marcar' : 'a flor abre na $_vezesª vez',
                      style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas),
                    ),
                  ),
                ],
              ),
              _rotulo('Dias'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final d in _ordemDias)
                    Semantics(
                      selected: _dias.contains(d),
                      button: true,
                      label: _nomeDia[d],
                      child: Material(
                        color: _dias.contains(d) ? PixelCores.verde : PixelCores.fundoItem,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() {
                            if (!_dias.remove(d)) _dias.add(d);
                          }),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: Text(_letraDia[d]!,
                                  style: PixelTexto.corpo(
                                      tamanho: 15, peso: 800, cor: _dias.contains(d) ? PixelCores.tinta : PixelCores.creme)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: Text(_resumoDias, style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas))),
                  if (_dias.length != 7)
                    PixelBotao(
                      rotulo: 'Todo dia',
                      tipo: PixelBotaoTipo.solto,
                      altura: 36,
                      aoTocar: () => setState(() => _dias = {1, 2, 3, 4, 5, 6, 7}),
                    ),
                ],
              ),
              _rotulo('Período'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in PeriodoHabito.values)
                    PixelFicha(rotulo: kNomesPeriodo[p]!, ligada: _periodo == p, aoTocar: () => setState(() => _periodo = p)),
                ],
              ),
              _rotulo('Lembretes'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _lembretes)
                    PixelBotao(
                      rotulo: '$t  ×',
                      altura: 38,
                      aoTocar: () => setState(() => _lembretes = [..._lembretes]..remove(t)),
                    ),
                  PixelBotao(rotulo: 'Horário', icone: PixelIcones.mais, altura: 38, aoTocar: _addLembrete),
                ],
              ),
              const SizedBox(height: 6),
              Text(_dicaLembretes,
                  style: PixelTexto.corpo(tamanho: 13.5, peso: 500, cor: PixelCores.lilas)),
              const SizedBox(height: 22),
              Row(
                children: [
                  if (editando) ...[
                    PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: _salvando ? null : _apagar),
                    const Spacer(),
                  ] else
                    const Spacer(),
                  PixelBotao(rotulo: 'Cancelar', aoTocar: _salvando ? null : () => Navigator.of(context).pop()),
                  const SizedBox(width: 10),
                  PixelBotao(rotulo: 'Salvar', tipo: PixelBotaoTipo.principal, aoTocar: _salvando ? null : _salvar),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
