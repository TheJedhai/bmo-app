import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../calendar/data/calendar_providers.dart';
import '../../calendar/data/calendar_visibility_provider.dart';
import '../../calendar/data/models/calendar_event.dart';
import '../../calendar/presentation/widgets/event_form_modal.dart';
import '../../missions/data/models/task.dart';
import '../../missions/presentation/widgets/task_form_modal.dart';
import '../widgets/pixel_kit.dart';

/// Calendário no estilo Pixel (quadro "Calendário"): mês em grade, com
/// Dia e Semana em lista, e a agenda do dia escolhido. Usa os mesmos
/// eventos, calendários visíveis e missões da tela antiga.
class PixelCalendarioScreen extends ConsumerStatefulWidget {
  const PixelCalendarioScreen({super.key});

  @override
  ConsumerState<PixelCalendarioScreen> createState() => _PixelCalendarioScreenState();
}

enum _Modo { dia, semana, mes }

const _nomesDia = ['Domingo', 'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado'];
const _nomesMes = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];
const _semanaCurta = ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'];
const _corMissao = PixelCores.amarelo;

/// Um evento ou uma missão num dia.
class _Item {
  const _Item({required this.titulo, required this.hora, required this.minutos, required this.cor, required this.origem, this.evento, this.tarefa});

  final String titulo;
  final String hora; // "18:30" ou "dia todo"
  final int minutos; // para ordenar; -1 = dia todo
  final Color cor;
  final String origem; // nome do calendário ou "Missão"
  final CalendarEvent? evento;
  final Task? tarefa;
}

class _PixelCalendarioScreenState extends ConsumerState<PixelCalendarioScreen> {
  _Modo _modo = _Modo.mes;
  late DateTime _dia = _soDia(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final mes = ref.watch(visibleMonthProvider);
    final escondidos = ref.watch(calendarVisibilityProvider);
    final verMissoes = ref.watch(missionsCalendarVisibilityProvider);
    final calendarios = ref.watch(calendarsByIdProvider);
    final eventosAsync = ref.watch(eventsProvider(mes));
    final tarefas = verMissoes ? (ref.watch(calendarTasksProvider(mes)).valueOrNull ?? const <Task>[]) : const <Task>[];
    final eventos = filterVisibleEvents(eventosAsync.valueOrNull ?? const <CalendarEvent>[], escondidos);
    final hoje = _soDia(DateTime.now());

    // Agrupa tudo por dia. Missões atrasadas aparecem em hoje, como na tela antiga.
    final porDia = <DateTime, List<_Item>>{};
    void add(DateTime d, _Item i) => porDia.putIfAbsent(_soDia(d), () => []).add(i);
    for (final e in eventos) {
      final cal = e.calendar ?? calendarios[e.calendarId];
      final hora = (e.allDay || e.startTime == null) ? 'dia todo' : _hora(e.startTime!);
      add(e.occurrenceDate, _Item(
        titulo: e.title?.trim().isNotEmpty == true ? e.title!.trim() : 'Sem título',
        hora: hora,
        minutos: hora == 'dia todo' ? -1 : _minutos(e.startTime),
        cor: _cor(cal?.color),
        origem: cal?.name ?? 'Calendário',
        evento: e,
      ));
    }
    for (final t in tarefas) {
      if (t.dueDate == null) continue;
      final d = t.isOverdue ? hoje : _soDia(t.dueDate!);
      add(d, _Item(
        titulo: t.title,
        hora: t.dueTime == null ? 'dia todo' : _hora(t.dueTime!),
        minutos: t.dueTime == null ? -1 : _minutos(t.dueTime),
        cor: _corMissao,
        origem: t.isOverdue ? 'Missão atrasada' : 'Missão',
        tarefa: t,
      ));
    }
    for (final l in porDia.values) {
      l.sort((a, b) => a.minutos.compareTo(b.minutos));
    }
    List<_Item> doDia(DateTime d) => porDia[_soDia(d)] ?? const [];

    final agenda = doDia(_dia);
    final ehHoje = _dia == hoje;
    final sub = agenda.isEmpty
        ? 'dia ${_dia.day} livre'
        : '${agenda.length} ${agenda.length == 1 ? 'item' : 'itens'} ${ehHoje ? 'hoje' : 'no dia ${_dia.day}'}';
    final tituloDia = '${_nomesDia[_dia.weekday % 7]}, ${_dia.day}';

    void mudarMes(int passo) {
      final novo = DateTime(mes.year, mes.month + passo, 1);
      ref.read(visibleMonthProvider.notifier).state = (year: novo.year, month: novo.month);
      setState(() => _dia = (novo.year == hoje.year && novo.month == hoje.month) ? hoje : novo);
    }

    final navMes = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _BotaoSeta(icone: PixelIcones.setaEsq, rotulo: 'Mês anterior', aoTocar: () => mudarMes(-1)),
        Text(
          mes.year == hoje.year ? _nomesMes[mes.month - 1] : '${_nomesMes[mes.month - 1]} ${mes.year}',
          style: PixelTexto.titulo(30),
        ),
        _BotaoSeta(icone: PixelIcones.setaDir, rotulo: 'Próximo mês', aoTocar: () => mudarMes(1)),
      ],
    );
    final modos = Container(
      decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (m, nome) in const [(_Modo.dia, 'Dia'), (_Modo.semana, 'Semana'), (_Modo.mes, 'Mês')])
            Semantics(
              selected: _modo == m,
              button: true,
              child: InkWell(
                onTap: () => setState(() => _modo = m),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: pixelLargo(context) ? 16 : 11),
                  child: Text(nome, style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: _modo == m ? PixelCores.amareloTexto : PixelCores.creme)),
                ),
              ),
            ),
        ],
      ),
    );
    final botaoCalendarios = PixelBotao(rotulo: 'Calendários', icone: PixelIcones.filtro, aoTocar: () => context.go('/calendarios'));
    final novoEvento = PixelBotao(rotulo: 'Novo evento', icone: PixelIcones.mais, tipo: PixelBotaoTipo.principal, aoTocar: _novoEvento);

    final largo = pixelLargo(context);
    final grade = _Grade(
      mes: mes,
      dia: _dia,
      hoje: hoje,
      largo: largo,
      doDia: doDia,
      aoEscolher: (d) => setState(() => _dia = d),
    );
    final lista = _modo == _Modo.mes ? null : _Lista(linhas: _linhas(doDia), aoTocar: _abrir);
    final listaAgenda = _Agenda(itens: agenda, aoTocar: _abrir);
    final carregando = eventosAsync.isLoading && eventos.isEmpty;
    final erro = eventosAsync.hasError
        ? PixelAviso('Não consegui carregar os eventos.', acao: () => ref.read(eventsProvider(mes).notifier).refresh())
        : null;

    final cabecalho = PixelCabecalho(titulo: 'Calendário', sub: carregando ? 'carregando...' : sub, desenho: PixelDesenhos.calendario);

    if (largo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(40, 14, 40, 30),
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [navMes, Wrap(spacing: 12, runSpacing: 12, children: [modos, botaoCalendarios])],
                ),
                const SizedBox(height: 14),
                if (erro != null) erro,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: lista ?? grade),
                    const SizedBox(width: 34),
                    SizedBox(
                      width: 270,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tituloDia, style: PixelTexto.titulo()),
                          const SizedBox(height: 6),
                          listaAgenda,
                          const SizedBox(height: 10),
                          novoEvento,
                        ],
                      ),
                    ),
                  ],
                ),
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Row(children: [modos, const Spacer(), botaoCalendarios]),
              const SizedBox(height: 6),
              Center(child: navMes),
              const SizedBox(height: 6),
              if (erro != null) erro,
              if (lista == null) ...[grade, const SizedBox(height: 10)],
              Row(
                children: [
                  Expanded(child: Text(tituloDia, style: PixelTexto.titulo())),
                  novoEvento,
                ],
              ),
              const SizedBox(height: 6),
              lista ?? listaAgenda,
            ],
          ),
        ),
      ],
    );
  }

  List<_Linha> _linhas(List<_Item> Function(DateTime) doDia) {
    if (_modo == _Modo.semana) {
      final inicio = _dia.subtract(Duration(days: _dia.weekday % 7));
      return [
        for (var i = 0; i < 7; i++)
          () {
            final d = DateTime(inicio.year, inicio.month, inicio.day + i);
            return _Linha('${_semanaCurta[i]}, ${d.day}', d == _dia ? PixelCores.amareloTexto : PixelCores.lilas, doDia(d));
          }(),
      ];
    }
    final itens = doDia(_dia);
    return [
      _Linha('dia todo', PixelCores.lilas, itens.where((i) => i.minutos < 0).toList()),
      for (var h = 6; h <= 23; h++)
        _Linha('$h:00', PixelCores.lilas, itens.where((i) => i.minutos >= 0 && i.minutos ~/ 60 == h).toList()),
    ];
  }

  Future<void> _novoEvento() async {
    final r = await showEventFormModal(context, initialDate: _dia);
    if (r != null && mounted) {
      ref.read(eventsProvider(ref.read(visibleMonthProvider)).notifier).refresh();
    }
  }

  Future<void> _abrir(_Item i) async {
    final mes = ref.read(visibleMonthProvider);
    if (i.evento != null) {
      final r = await showEventFormModal(context, event: i.evento);
      if (r != null && mounted) ref.read(eventsProvider(mes).notifier).refresh();
    } else if (i.tarefa != null) {
      await showDialog<void>(context: context, builder: (_) => TaskFormModal(task: i.tarefa));
      if (mounted) ref.read(calendarTasksProvider(mes).notifier).refresh();
    }
  }
}

DateTime _soDia(DateTime d) => DateTime(d.year, d.month, d.day);

int _minutos(String? h) {
  final p = h?.split(':');
  if (p == null || p.length < 2) return -1;
  return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
}

String _hora(String h) {
  final p = h.split(':');
  if (p.length < 2) return h;
  return '${int.tryParse(p[0]) ?? p[0]}:${p[1].padLeft(2, '0')}';
}

Color _cor(String? hex) {
  final limpo = (hex ?? '').replaceFirst('#', '');
  final v = int.tryParse(limpo, radix: 16);
  if (v == null || limpo.length != 6) return PixelCores.azul;
  return Color(0xFF000000 | v);
}

/// Tom mais escuro do pontinho, para ler em cima do dia escolhido (creme).
Color _escuro(Color c) => Color.lerp(c, Colors.black, .38)!;

class _Linha {
  const _Linha(this.rotulo, this.cor, this.itens);
  final String rotulo;
  final Color cor;
  final List<_Item> itens;
}

class _BotaoSeta extends StatelessWidget {
  const _BotaoSeta({required this.icone, required this.rotulo, required this.aoTocar});

  final List<String> icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: rotulo,
        child: InkResponse(
          onTap: aoTocar,
          radius: 22,
          child: SizedBox(width: 44, height: 44, child: Center(child: PixelIcone(icone, cor: PixelCores.creme, cell: 2.4))),
        ),
      );
}

/// Pontinho de cor de um evento (quadrado de cantos cortados).
class _Ponto extends StatelessWidget {
  const _Ponto(this.cor, {this.tamanho = 7});

  final Color cor;
  final double tamanho;

  @override
  Widget build(BuildContext context) => PixelIcone(const ['.##.', '####', '####', '.##.'], cor: cor, cell: tamanho / 4);
}

class _Grade extends StatelessWidget {
  const _Grade({required this.mes, required this.dia, required this.hoje, required this.largo, required this.doDia, required this.aoEscolher});

  final MonthRange mes;
  final DateTime dia;
  final DateTime hoje;
  final bool largo;
  final List<_Item> Function(DateTime) doDia;
  final ValueChanged<DateTime> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final primeiro = DateTime(mes.year, mes.month, 1);
    final inicio = primeiro.subtract(Duration(days: primeiro.weekday % 7));
    final diasNoMes = DateTime(mes.year, mes.month + 1, 0).day;
    final celulas = ((primeiro.weekday % 7) + diasNoMes) > 35 ? 42 : 35;
    final gap = largo ? 6.0 : 3.0;

    Widget celula(DateTime d) {
      final fora = d.month != mes.month;
      final sel = d == dia;
      final ehHoje = d == hoje;
      final itens = fora ? const <_Item>[] : doDia(d);
      final fundo = sel ? PixelCores.escolhido : ehHoje ? PixelCores.roxo : fora ? Colors.transparent : PixelCores.fundoItem;
      final tinta = sel ? PixelCores.escolhidoTinta : fora ? PixelCores.forado : PixelCores.creme;
      final rotulo = 'dia ${d.day}, ${itens.length} ${itens.length == 1 ? 'item' : 'itens'}';
      final numero = Text('${d.day}', style: PixelTexto.corpo(tamanho: largo ? 17 : 16, peso: 700, cor: tinta, altura: largo ? 20 / 17 : 19 / 16));
      return Semantics(
        button: true,
        selected: sel,
        label: rotulo,
        excludeSemantics: true,
        child: Material(
          color: fundo,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: fora ? null : () => aoEscolher(d),
            child: largo
                ? Container(
                    constraints: const BoxConstraints(minHeight: 86),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        numero,
                        for (final i in itens.take(3))
                          Row(
                            children: [
                              _Ponto(sel ? _escuro(i.cor) : i.cor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(i.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 13.5, cor: tinta, altura: 18 / 13.5)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  )
                : SizedBox(
                    height: 45,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        numero,
                        const SizedBox(height: 2),
                        SizedBox(
                          height: 9,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final i in itens.take(3)) Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: _Ponto(sel ? _escuro(i.cor) : i.cor, tamanho: 6)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
    }

    final linhas = <Widget>[
      Row(
        children: [
          for (final s in _semanaCurta)
            Expanded(child: Center(child: Text(s, style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas, altura: 22 / 14)))),
        ],
      ),
    ];
    for (var semana = 0; semana < celulas ~/ 7; semana++) {
      linhas.add(SizedBox(height: gap));
      linhas.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(child: celula(DateTime(inicio.year, inicio.month, inicio.day + semana * 7 + i))),
            ],
          ],
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: linhas);
  }
}

class _Agenda extends StatelessWidget {
  const _Agenda({required this.itens, required this.aoTocar});

  final List<_Item> itens;
  final ValueChanged<_Item> aoTocar;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) {
      return Text('Nada marcado. Dia livre.', style: PixelTexto.corpo(tamanho: 16, cor: PixelCores.lilas));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final i in itens)
          InkWell(
            onTap: () => aoTocar(i),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  SizedBox(width: 60, child: Text(i.hora, style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: PixelCores.lilas))),
                  _Ponto(i.cor, tamanho: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.titulo, style: PixelTexto.corpo(tamanho: 16.5, altura: 20 / 16.5)),
                          Text(i.origem, style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.linhas, required this.aoTocar});

  final List<_Linha> linhas;
  final ValueChanged<_Item> aoTocar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in linhas)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 74, child: Text(l.rotulo, style: PixelTexto.corpo(tamanho: 15, peso: 700, cor: l.cor, altura: 24 / 15))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final i in l.itens)
                          InkWell(
                            onTap: () => aoTocar(i),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                children: [
                                  _Ponto(i.cor, tamanho: 9),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      i.minutos < 0 ? i.titulo : '${i.hora}  ${i.titulo}',
                                      style: PixelTexto.corpo(tamanho: 16, altura: 24 / 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
}
