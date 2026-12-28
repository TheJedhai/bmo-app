import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../missions/data/missions_client.dart';
import '../../missions/data/missions_providers.dart';
import '../../missions/data/models/folder.dart';
import '../../missions/data/models/task.dart';
import '../../missions/presentation/selected_view_provider.dart';
import '../../missions/presentation/widgets/folder_form_modal.dart';
import '../../missions/presentation/widgets/task_form_modal.dart';
import '../widgets/pixel_kit.dart';

/// Missões no estilo Pixel (quadro "Missões"). Usa os mesmos dados e as
/// mesmas ações da tela antiga: listas Hoje/Todas/Urgentes, pastas,
/// grupos por prazo, etapas, editar, mover e apagar.
class PixelMissoesScreen extends ConsumerStatefulWidget {
  const PixelMissoesScreen({super.key});

  @override
  ConsumerState<PixelMissoesScreen> createState() => _PixelMissoesScreenState();
}

enum _Grupo { vencidas, hoje, amanha, emBreve, semPrazo }

const _nomesGrupo = {
  _Grupo.vencidas: 'Vencidas',
  _Grupo.hoje: 'Hoje',
  _Grupo.amanha: 'Amanhã',
  _Grupo.emBreve: 'Em breve',
  _Grupo.semPrazo: 'Sem prazo',
};

const TasksFilter _todasPendentes = (status: 'pending', folderId: null, parentId: 0, includeSubtasks: true);

class _PixelMissoesScreenState extends ConsumerState<PixelMissoesScreen> {
  bool _verFeitas = false;
  int? _menuAberto;

  int? get _pastaDaVista => switch (ref.read(currentViewProvider)) {
        FolderView(:final folderId) => folderId,
        _ => null,
      };

  TasksFilter _filtro(int? pasta) => (
        status: _verFeitas ? null : 'pending',
        folderId: pasta,
        parentId: 0,
        includeSubtasks: true,
      );

  @override
  Widget build(BuildContext context) {
    final vista = ref.watch(currentViewProvider);
    final pasta = switch (vista) {
      FolderView(:final folderId) => folderId,
      _ => null,
    };
    final pastas = ref.watch(foldersProvider).valueOrNull ?? const <Folder>[];
    final pendentes = ref.watch(tasksProvider(_todasPendentes)).valueOrNull ?? const <Task>[];
    final tarefasAsync = ref.watch(tasksProvider(_filtro(pasta)));

    final hoje = _hoje();
    final contaHoje = pendentes.where((t) => _ehDeHoje(t, hoje)).length;
    final sub = contaHoje == 0 ? 'Tudo em dia hoje' : '$contaHoje esperando hoje';

    int contar(MissionsView v) => pendentes.where((t) => _cabe(v, t, hoje)).length;

    final listas = <(String, MissionsView)>[
      ('Hoje', const TodayTasks()),
      ('Todas', const AllTasks()),
      ('Urgentes', const UrgentTasks()),
    ];
    bool ligada(MissionsView v) => switch ((v, vista)) {
          (TodayTasks(), TodayTasks()) => true,
          (AllTasks(), AllTasks()) => true,
          (UrgentTasks(), UrgentTasks()) => true,
          (FolderView(folderId: final a), FolderView(folderId: final b)) => a == b,
          _ => false,
        };
    void escolher(MissionsView v) {
      ref.read(currentViewProvider.notifier).setView(v);
      setState(() => _menuAberto = null);
    }

    final lista = tarefasAsync.when<List<Widget>>(
      loading: () => const [PixelAviso('Carregando as missões...')],
      error: (e, _) => [
        PixelAviso('Não consegui carregar as missões.', acao: () => ref.read(tasksProvider(_filtro(pasta)).notifier).refresh()),
      ],
      data: (tarefas) {
        final visiveis = tarefas.where((t) => t.status != TaskStatus.cancelled && _cabe(vista, t, hoje)).toList();
        final grupos = <_Grupo, List<Task>>{for (final g in _Grupo.values) g: []};
        for (final t in visiveis) {
          grupos[_grupoDe(t, hoje)]!.add(t);
        }
        for (final g in grupos.values) {
          g.sort(_ordem);
        }
        final secoes = <Widget>[];
        for (final g in _Grupo.values) {
          if (vista is TodayTasks && g != _Grupo.vencidas && g != _Grupo.hoje) continue;
          final itens = grupos[g]!;
          if (itens.isEmpty) continue;
          secoes.add(_Secao(
            titulo: _nomesGrupo[g]!,
            vencida: g == _Grupo.vencidas,
            filhos: [
              for (final t in itens)
                _LinhaMissao(
                  tarefa: t,
                  vencida: g == _Grupo.vencidas,
                  aberta: _menuAberto == t.id,
                  aoConcluir: (id) => _concluir(id),
                  aoAbrir: () => setState(() => _menuAberto = _menuAberto == t.id ? null : t.id),
                  aoEditar: () => _editar(t),
                  aoMover: () => _mover(t, pastas),
                  aoApagar: () => _apagar(t),
                ),
            ],
          ));
        }
        if (secoes.isEmpty) {
          return [PixelAviso(_verFeitas ? 'Nada por aqui.' : 'Nenhuma missão esperando. Tudo em dia.')];
        }
        return secoes;
      },
    );

    final novaMissao = PixelBotao(
      rotulo: 'Nova missão',
      icone: PixelIcones.mais,
      tipo: PixelBotaoTipo.principal,
      aoTocar: () => _nova(pasta),
    );
    final feitas = PixelBotao(
      rotulo: _verFeitas ? 'Esconder feitas' : 'Ver feitas',
      aoTocar: () => setState(() => _verFeitas = !_verFeitas),
    );

    final cabecalho = PixelCabecalho(titulo: 'Missões', sub: sub, desenho: PixelDesenhos.tulipa);

    if (pixelLargo(context)) {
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
                    width: 230,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Listas', style: PixelTexto.titulo(28))),
                        for (final (nome, v) in listas)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PixelItemLista(rotulo: nome, ligado: ligada(v), direita: '${contar(v)}', aoTocar: () => escolher(v)),
                          ),
                        const SizedBox(height: 12),
                        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Pastas', style: PixelTexto.titulo(28))),
                        for (final p in pastas)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PixelItemLista(
                              rotulo: p.name,
                              ligado: ligada(FolderView(p.id)),
                              direita: '${contar(FolderView(p.id))}',
                              aoTocar: () => escolher(FolderView(p.id)),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PixelBotao(
                            rotulo: 'Nova pasta',
                            icone: PixelIcones.mais,
                            aoTocar: () => showDialog<void>(context: context, barrierColor: Colors.black54, builder: (_) => const FolderFormModal()),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Row(children: [novaMissao, const Spacer(), feitas]),
                        const SizedBox(height: 14),
                        _DuasColunas(filhos: lista),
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
              for (final (nome, v) in listas)
                Padding(padding: const EdgeInsets.only(right: 8), child: PixelFicha(rotulo: nome, ligada: ligada(v), aoTocar: () => escolher(v))),
              for (final p in pastas)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PixelFicha(rotulo: p.name, ligada: ligada(FolderView(p.id)), aoTocar: () => escolher(FolderView(p.id))),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            children: [
              for (final w in lista) Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(children: [Expanded(child: novaMissao), const SizedBox(width: 10), Expanded(child: feitas)]),
        ),
      ],
    );
  }

  // ---------------- Ações (as mesmas da tela antiga) ----------------

  void _recarregar() {
    ref.read(tasksProvider(_filtro(_pastaDaVista)).notifier).refresh();
    ref.read(tasksProvider(_todasPendentes).notifier).refresh();
  }

  Future<void> _concluir(int id) async {
    final notifier = ref.read(tasksProvider(_filtro(_pastaDaVista)).notifier);
    try {
      await notifier.complete(id);
      ref.read(tasksProvider(_todasPendentes).notifier).refresh();
    } on MissionsApiException catch (e) {
      if (!mounted) return;
      pixelAvisoRapido(
        context,
        e.errorCode == 'parent_blocked_by_pending_subtasks' ? 'Conclua as etapas primeiro' : e.message,
      );
    }
  }

  void _nova(int? pasta) {
    showDialog<void>(context: context, builder: (_) => TaskFormModal(initialFolderId: pasta)).then((_) => _recarregar());
  }

  void _editar(Task t) {
    setState(() => _menuAberto = null);
    showDialog<void>(context: context, builder: (_) => TaskFormModal(task: t)).then((_) => _recarregar());
  }

  Future<void> _mover(Task t, List<Folder> pastas) async {
    final escolhida = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: PixelCores.fundoItem,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 6), child: Text('Mover para', style: PixelTexto.titulo())),
            for (final p in pastas)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                child: PixelItemLista(rotulo: p.name, ligado: p.id == t.folderId, aoTocar: () => Navigator.of(ctx).pop(p.id)),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (escolhida == null || !mounted) return;
    setState(() => _menuAberto = null);
    try {
      await ref.read(tasksProvider(_filtro(_pastaDaVista)).notifier).edit(t.id, folderId: escolhida);
      _recarregar();
    } on MissionsApiException catch (e) {
      if (mounted) pixelAvisoRapido(context, e.message);
    }
  }

  Future<void> _apagar(Task t) async {
    final etapas = t.subtasks?.length ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Apagar a missão?', style: PixelTexto.titulo()),
        content: Text(
          etapas > 0 ? '"${t.title}" e as $etapas etapas dela vão sumir.' : '"${t.title}" vai sumir.',
          style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas),
        ),
        actions: [
          PixelBotao(rotulo: 'Cancelar', aoTocar: () => Navigator.of(ctx).pop(false)),
          PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _menuAberto = null);
    try {
      await ref.read(tasksProvider(_filtro(_pastaDaVista)).notifier).delete(t.id);
      ref.read(tasksProvider(_todasPendentes).notifier).refresh();
    } on MissionsApiException catch (e) {
      if (mounted) pixelAvisoRapido(context, e.message);
    }
  }
}

// ---------------- Regras de lista e prazo ----------------

DateTime _hoje() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime? _dia(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day);

bool _ehDeHoje(Task t, DateTime hoje) {
  final d = _dia(t.dueDate);
  return t.status == TaskStatus.pending && d != null && !d.isAfter(hoje);
}

bool _cabe(MissionsView v, Task t, DateTime hoje) => switch (v) {
      TodayTasks() => _dia(t.dueDate) != null && !_dia(t.dueDate)!.isAfter(hoje),
      UrgentTasks() => t.priority >= 1,
      FolderView(:final folderId) => t.folderId == folderId,
      AllTasks() => true,
    };

_Grupo _grupoDe(Task t, DateTime hoje) {
  final d = _dia(t.dueDate);
  if (d == null) return _Grupo.semPrazo;
  if (d.isBefore(hoje)) return _Grupo.vencidas;
  if (d == hoje) return _Grupo.hoje;
  if (d == hoje.add(const Duration(days: 1))) return _Grupo.amanha;
  return _Grupo.emBreve;
}

int _minutos(String? h) {
  final p = h?.split(':');
  if (p == null || p.length < 2) return 1 << 20;
  return (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
}

int _ordem(Task a, Task b) {
  final s = a.sortOrder.compareTo(b.sortOrder);
  if (s != 0) return s;
  final t = _minutos(a.dueTime).compareTo(_minutos(b.dueTime));
  if (t != 0) return t;
  return a.createdAt.compareTo(b.createdAt);
}

const _semana = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
const _meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

String _hora(String? h) {
  if (h == null) return '';
  final p = h.split(':');
  if (p.length < 2) return h;
  return '${int.tryParse(p[0]) ?? p[0]}:${p[1].padLeft(2, '0')}';
}

/// Linha de baixo de cada missão, como no quadro ("18:30, todo dia").
String _meta(Task t, DateTime hoje) {
  final partes = <String>[];
  final d = _dia(t.dueDate);
  final hora = _hora(t.dueTime);
  if (d != null) {
    final dias = d.difference(hoje).inDays;
    if (dias == -1) {
      partes.add('venceu ontem');
    } else if (dias < -1) {
      partes.add('venceu dia ${d.day}/${d.month}');
    } else if (dias > 1) {
      partes.add(dias < 7 ? _semana[d.weekday - 1] : '${_semana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}');
    }
  }
  if (hora.isNotEmpty) partes.add(hora);
  switch (t.recurrenceType) {
    case RecurrenceType.daily:
      partes.add('todo dia');
    case RecurrenceType.weekly:
      partes.add('toda semana');
    case RecurrenceType.monthly:
      partes.add('todo mês');
    case null:
      break;
  }
  if (t.reminderMinutesBefore != null) partes.add('com aviso');
  if (t.status == TaskStatus.done) partes.add('feita');
  return partes.join(', ');
}

// ---------------- Peças da tela ----------------

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.vencida, required this.filhos});

  final String titulo;
  final bool vencida;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titulo, style: PixelTexto.titulo(26, vencida ? PixelCores.perigo : PixelCores.creme)),
        const SizedBox(height: 8),
        for (final f in filhos) Padding(padding: const EdgeInsets.only(bottom: 8), child: f),
      ],
    );
  }
}

/// No computador as seções vão em duas colunas, como no quadro.
class _DuasColunas extends StatelessWidget {
  const _DuasColunas({required this.filhos});

  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 706 || filhos.length < 2) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final f in filhos) Padding(padding: const EdgeInsets.only(bottom: 18), child: f)],
        );
      }
      final esq = <Widget>[], dir = <Widget>[];
      for (var i = 0; i < filhos.length; i++) {
        (i.isEven ? esq : dir).add(Padding(padding: const EdgeInsets.only(bottom: 18), child: filhos[i]));
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: esq)),
          const SizedBox(width: 26),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: dir)),
        ],
      );
    });
  }
}

class _LinhaMissao extends StatelessWidget {
  const _LinhaMissao({
    required this.tarefa,
    required this.vencida,
    required this.aberta,
    required this.aoConcluir,
    required this.aoAbrir,
    required this.aoEditar,
    required this.aoMover,
    required this.aoApagar,
  });

  final Task tarefa;
  final bool vencida;
  final bool aberta;
  final ValueChanged<int> aoConcluir;
  final VoidCallback aoAbrir;
  final VoidCallback aoEditar;
  final VoidCallback aoMover;
  final VoidCallback aoApagar;

  @override
  Widget build(BuildContext context) {
    final t = tarefa;
    final feita = t.status == TaskStatus.done;
    final etapas = (t.subtasks ?? const <Task>[]).where((s) => s.status != TaskStatus.cancelled).toList();
    final feitasEtapas = etapas.where((s) => s.status == TaskStatus.done).length;
    final meta = etapas.isNotEmpty ? '$feitasEtapas de ${etapas.length} etapas' : _meta(t, _hoje());

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: aberta ? PixelCores.destaque : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  checked: feita,
                  label: feita ? '${t.title}, feita' : 'Concluir ${t.title}',
                  child: InkResponse(
                    onTap: feita ? null : () => aoConcluir(t.id),
                    radius: 24,
                    child: SizedBox(
                      width: 44,
                      height: 48,
                      child: Center(child: PixelDesenho(feita ? PixelDesenhos.caixaFeita : PixelDesenhos.caixaVazia, cell: 2.5)),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, style: PixelTexto.corpo(tamanho: 16.5, altura: 21 / 16.5)),
                        if (meta.isNotEmpty)
                          Text(meta, style: PixelTexto.corpo(tamanho: 14, cor: vencida ? PixelCores.perigo : PixelCores.lilas, altura: 19 / 14)),
                      ],
                    ),
                  ),
                ),
                if (t.recurrenceType != null)
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: PixelDesenho(PixelDesenhos.tulipa, cell: 1.9)),
                if (t.priority >= 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: PixelIcone(PixelIcones.bandeira, cor: t.priority >= 2 ? PixelCores.coral : PixelCores.amarelo, cell: 2),
                  ),
                Semantics(
                  button: true,
                  label: 'Mais opções',
                  expanded: aberta,
                  child: InkResponse(
                    onTap: aoAbrir,
                    radius: 22,
                    child: const SizedBox(width: 40, height: 48, child: Center(child: PixelIcone(PixelIcones.pontos, cor: PixelCores.lilas, cell: 2))),
                  ),
                ),
              ],
            ),
          ),
          if (etapas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(52, 0, 12, 10),
              child: Column(
                children: [
                  for (final e in etapas)
                    InkWell(
                      onTap: e.status == TaskStatus.done ? null : () => aoConcluir(e.id),
                      child: SizedBox(
                        height: 36,
                        child: Row(
                          children: [
                            Container(width: 14, height: 14, color: e.status == TaskStatus.done ? PixelCores.verde : PixelCores.roxo),
                            const SizedBox(width: 10),
                            Expanded(child: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 15))),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (aberta)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Row(
                children: [
                  Expanded(child: PixelBotao(rotulo: 'Editar', aoTocar: aoEditar)),
                  const SizedBox(width: 8),
                  Expanded(child: PixelBotao(rotulo: 'Mover', aoTocar: aoMover)),
                  const SizedBox(width: 8),
                  Expanded(child: PixelBotao(rotulo: 'Apagar', tipo: PixelBotaoTipo.perigo, aoTocar: aoApagar)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
