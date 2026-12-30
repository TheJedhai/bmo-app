import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../coding/data/coding_client.dart';
import '../../coding/data/coding_providers.dart';
import '../../coding/data/coding_task_providers.dart';
import '../../coding/data/models/coding_project.dart';
import '../../coding/data/models/coding_task.dart';
import '../../coding/presentation/widgets/project_form_dialog.dart';
import '../widgets/pixel_kit.dart';

/// Coding no estilo Pixel (quadro "Coding"): fichas de projeto, as
/// tarefas com o estado e os passos, e as ações de cada tarefa. A
/// conversa, as regras e os detalhes continuam nas telas de antes.
class PixelCodingScreen extends ConsumerStatefulWidget {
  const PixelCodingScreen({super.key});

  @override
  ConsumerState<PixelCodingScreen> createState() => _PixelCodingScreenState();
}

class _PixelCodingScreenState extends ConsumerState<PixelCodingScreen> {
  int? _projeto;
  int? _aberta;
  bool _salvandoLocal = false;
  final Set<int> _ocupadas = {};

  @override
  Widget build(BuildContext context) {
    final largo = pixelLargo(context);
    final projetosAsync = ref.watch(projectsProvider);
    final projetos = projetosAsync.valueOrNull ?? const <CodingProject>[];
    final projeto = projetos.where((p) => p.id == _projeto).firstOrNull ?? projetos.firstOrNull;
    final tarefasAsync = projeto == null ? null : ref.watch(codingTasksProvider(projeto.id));
    final tarefas = tarefasAsync?.valueOrNull ?? const <CodingTask>[];
    final esperando = tarefas.where((t) => t.status == CodingTaskStatus.awaitingApproval || t.status == CodingTaskStatus.readyToJoin).length;
    final trabalhando = tarefas.where((t) => t.status == CodingTaskStatus.running).length;
    final sub = projeto == null
        ? (projetosAsync.isLoading ? 'abrindo os projetos...' : 'Nenhum projeto ainda')
        : esperando > 0
            ? '$esperando ${esperando == 1 ? 'esperando você' : 'esperando você'}'
            : trabalhando > 0
                ? '$trabalhando ${trabalhando == 1 ? 'tarefa andando' : 'tarefas andando'}'
                : projeto.name;

    void escolher(CodingProject p) => setState(() {
          _projeto = p.id;
          _aberta = null;
        });

    final lista = <Widget>[];
    if (projetosAsync.hasError && projetos.isEmpty) {
      lista.add(PixelAviso('Não consegui abrir os projetos.', acao: () => ref.read(projectsProvider.notifier).refresh()));
    } else if (projeto == null && !projetosAsync.isLoading) {
      lista.add(const PixelAviso('Crie um projeto para começar a programar.'));
    } else if (tarefasAsync != null) {
      tarefasAsync.when(
        loading: () => lista.add(const PixelAviso('Carregando as tarefas...')),
        error: (_, __) => lista.add(PixelAviso('Não consegui carregar as tarefas.', acao: () => ref.invalidate(codingTasksProvider(projeto!.id)))),
        data: (ts) {
          if (ts.isEmpty) {
            lista.add(const PixelAviso('Nenhuma tarefa neste projeto. Peça a primeira pela conversa.'));
          }
          for (final t in ts) {
            lista.add(_Tarefa(
              tarefa: t,
              aberta: _aberta == t.taskId,
              largo: largo,
              ocupada: _ocupadas.contains(t.taskId),
              aoTocar: () => setState(() => _aberta = _aberta == t.taskId ? null : t.taskId),
              aoAgir: (acao) => _agir(t, acao),
            ));
          }
        },
      );
    }

    final pedir = PixelBotao(
      rotulo: 'Pedir uma tarefa',
      icone: PixelIcones.chat,
      tipo: PixelBotaoTipo.principal,
      aoTocar: projeto == null ? null : () => context.go('/coding/${projeto.id}/chat'),
    );
    final regras = PixelBotao(
      rotulo: 'Configurações',
      icone: PixelIcones.filtro,
      aoTocar: projeto == null ? null : () => context.go('/coding/${projeto.id}/settings'),
    );
    // Coding em loop (modelo local trabalha sozinho, DeepSeek confere no fim).
    final loop = PixelBotao(
      rotulo: 'Em loop',
      icone: PixelIcones.estrela,
      tipo: PixelBotaoTipo.amarelo,
      aoTocar: projeto == null ? null : () => context.go('/coding/${projeto.id}/loop'),
    );
    final novo = PixelBotao(rotulo: 'Novo projeto', icone: PixelIcones.mais, aoTocar: _novoProjeto);
    // Excluir o projeto escolhido (estava no menu da tela antiga e faltava
    // aqui; pedido de 29/12/2026). Só apaga do BMO, nada no disco.
    final excluir = PixelBotao(
      rotulo: 'Excluir projeto',
      tipo: PixelBotaoTipo.perigo,
      aoTocar: projeto == null ? null : () => _excluir(projeto),
    );

    final cabecalho = PixelCabecalho(titulo: 'Coding', sub: sub, desenho: PixelDesenhos.monitor);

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
                    width: 230,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Projetos', style: PixelTexto.titulo(28))),
                        for (final p in projetos)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: PixelItemLista(rotulo: p.name, ligado: p.id == projeto?.id, aoTocar: () => escolher(p)),
                          ),
                        const SizedBox(height: 8),
                        Align(alignment: Alignment.centerLeft, child: novo),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 30),
                      children: [
                        Wrap(spacing: 10, runSpacing: 10, children: [pedir, loop, regras, excluir]),
                        const SizedBox(height: 14),
                        if (projeto != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: _cartaoLocal(projeto)),
                        for (final w in lista) Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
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
              for (final p in projetos)
                Padding(padding: const EdgeInsets.only(right: 8), child: PixelFicha(rotulo: p.name, ligada: p.id == projeto?.id, aoTocar: () => escolher(p))),
              novo,
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            children: [
              if (projeto != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: _cartaoLocal(projeto)),
              for (final w in lista) Padding(padding: const EdgeInsets.only(bottom: 10), child: w),
              if (projeto != null) Align(alignment: Alignment.centerLeft, child: excluir),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Row(children: [Expanded(child: pedir), const SizedBox(width: 10), Expanded(child: loop), const SizedBox(width: 10), Expanded(child: regras)]),
        ),
      ],
    );
  }

  /// Switch "Modelo local" do projeto: conversa e tarefas no Mac, e quando
  /// as tarefas rodam. Quem confere os passos fica em Configurações.
  Widget _cartaoLocal(CodingProject p) {
    final ocupado = _salvandoLocal;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Modelo local', style: PixelTexto.corpo(tamanho: 17.5, peso: 700)),
                    const SizedBox(height: 3),
                    Text(
                      p.localModel
                          ? 'Conversa e tarefas deste projeto rodam no Mac, sem DeepSeek antes.'
                          : 'Desligado: conversa e tarefas usam o DeepSeek.',
                      style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas),
                    ),
                  ],
                ),
              ),
              Switch(
                value: p.localModel,
                activeTrackColor: PixelCores.verde,
                onChanged: ocupado ? null : (v) => _mudarLocal(p, {'local_model': v}),
              ),
            ],
          ),
          if (p.localModel) ...[
            const SizedBox(height: 8),
            Container(height: 1, color: PixelCores.destaque),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text('Tarefas rodam', style: PixelTexto.corpo(tamanho: 15.5))),
                PixelFicha(
                  rotulo: 'Agora',
                  ligada: p.localWhen != 'noite',
                  aoTocar: () {
                    if (!ocupado && p.localWhen == 'noite') _mudarLocal(p, {'local_when': 'agora'});
                  },
                ),
                const SizedBox(width: 8),
                PixelFicha(
                  rotulo: 'À noite',
                  ligada: p.localWhen == 'noite',
                  aoTocar: () {
                    if (!ocupado && p.localWhen != 'noite') _mudarLocal(p, {'local_when': 'noite'});
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _mudarLocal(CodingProject p, Map<String, dynamic> dados) async {
    setState(() => _salvandoLocal = true);
    try {
      await ref.read(projectsProvider.notifier).updateProject(p.id, dados);
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui mudar o modelo local: $e');
    } finally {
      if (mounted) setState(() => _salvandoLocal = false);
    }
  }

  Future<void> _novoProjeto() async {
    final r = await ProjectFormDialog.show(context);
    if (r == null) return;
    try {
      final p = await ref.read(projectsProvider.notifier).createProject(r.toJson());
      if (mounted) setState(() => _projeto = p.id);
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui criar o projeto.');
    }
  }

  Future<void> _excluir(CodingProject p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Excluir "${p.name}"?', style: PixelTexto.titulo()),
        content: Text(
          'O projeto e o histórico de tarefas dele saem do BMO. A pasta no computador fica como está. Não dá para desfazer.',
          style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas),
        ),
        actions: [
          PixelBotao(rotulo: 'Cancelar', aoTocar: () => Navigator.of(ctx).pop(false)),
          PixelBotao(rotulo: 'Excluir', tipo: PixelBotaoTipo.perigo, aoTocar: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(projectsProvider.notifier).deleteProject(p.id);
      if (mounted) {
        setState(() {
          if (_projeto == p.id) _projeto = null;
          _aberta = null;
        });
      }
    } on CodingApiException catch (e) {
      if (!mounted) return;
      pixelAvisoRapido(
        context,
        e.statusCode == 409
            ? 'Tem uma tarefa rodando nesse projeto. Pare ela antes de excluir.'
            : 'Não consegui excluir o projeto.',
      );
    } catch (_) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui excluir o projeto.');
    }
  }

  Future<void> _agir(CodingTask t, _Acao acao) async {
    switch (acao) {
      case _Acao.detalhes:
        context.go('/coding/tasks/${t.taskId}');
        return;
      case _Acao.conversa:
        context.go('/coding/${t.projectId}/chat');
        return;
      case _Acao.juntar:
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: PixelCores.fundoItem,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text('Juntar na base?', style: PixelTexto.titulo()),
            content: Text(
              'A branch da tarefa é juntada na branch base, sem push. Se der conflito, a tarefa trava.',
              style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.lilas),
            ),
            actions: [
              PixelBotao(rotulo: 'Voltar', aoTocar: () => Navigator.of(ctx).pop(false)),
              PixelBotao(rotulo: 'Juntar', tipo: PixelBotaoTipo.principal, aoTocar: () => Navigator.of(ctx).pop(true)),
            ],
          ),
        );
        if (ok != true) return;
      case _Acao.modelo:
        await _trocarModelo(t);
        return;
      case _Acao.cancelar:
      case _Acao.retomar:
        break;
    }
    if (!mounted) return;
    final client = ref.read(codingClientProvider);
    setState(() => _ocupadas.add(t.taskId));
    try {
      final novo = await switch (acao) {
        _Acao.juntar => client.mergeTask(t.taskId),
        _Acao.retomar => client.resumeTask(t.taskId),
        _ => client.cancelTask(t.taskId),
      };
      ref.read(codingTaskLiveProvider(t.taskId).notifier).applyStatus(novo);
      ref.invalidate(codingTaskProvider(t.taskId));
      ref.invalidate(codingTasksProvider(t.projectId));
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não deu certo agora: $e');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(t.taskId));
    }
  }

  Future<void> _trocarModelo(CodingTask t) async {
    final escolhido = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Qual modelo?', style: PixelTexto.titulo()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final m in kCodingModels)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: m == t.model ? PixelCores.destaque : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(ctx).pop(m),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(codingModelLabel(m), style: PixelTexto.corpo(tamanho: 16.5, peso: 700)),
                          const SizedBox(height: 2),
                          Text(codingModelHint(m), style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Text(
              'Vale a partir da próxima tentativa do passo.',
              style: PixelTexto.corpo(tamanho: 13.5, cor: PixelCores.lilas),
            ),
          ],
        ),
        actions: [
          PixelBotao(rotulo: 'Voltar', aoTocar: () => Navigator.of(ctx).pop()),
        ],
      ),
    );
    if (escolhido == null || escolhido == t.model || !mounted) return;
    setState(() => _ocupadas.add(t.taskId));
    try {
      final novo = await ref.read(codingClientProvider).setTaskModel(t.taskId, escolhido);
      ref.read(codingTaskLiveProvider(t.taskId).notifier).applyStatus(novo);
      ref.invalidate(codingTaskProvider(t.taskId));
      ref.invalidate(codingTasksProvider(t.projectId));
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui trocar o modelo: $e');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(t.taskId));
    }
  }
}

enum _Acao { juntar, cancelar, retomar, conversa, detalhes, modelo }

/// Estado em palavras e cor, como no quadro.
(String, Color) _estado(CodingTask t) => switch (t.status) {
      CodingTaskStatus.draft => ('Rascunho', PixelCores.lilas),
      CodingTaskStatus.awaitingApproval => ('Esperando você aprovar', PixelCores.amarelo),
      CodingTaskStatus.running when t.waitingLocal == 'noite' => ('Esperando a noite (modelo local)', PixelCores.amareloTexto),
      CodingTaskStatus.running when t.waitingLocal != null => ('Esperando o modelo local', PixelCores.amareloTexto),
      CodingTaskStatus.running => (
          t.stepsTotal > 0 ? 'Trabalhando, passo ${t.currentStep.clamp(1, t.stepsTotal)} de ${t.stepsTotal}' : 'Trabalhando',
          PixelCores.azul
        ),
      CodingTaskStatus.readyToJoin => ('Pronta para juntar', PixelCores.verde),
      CodingTaskStatus.joined => ('Juntada', PixelCores.lilas),
      CodingTaskStatus.blocked => (t.currentStep > 0 ? 'Travou no passo ${t.currentStep}' : 'Travou', PixelCores.perigo),
      CodingTaskStatus.cancelled => ('Cancelada', PixelCores.lilas),
    };

Color _corPasso(CodingStepStatus s) => switch (s) {
      CodingStepStatus.done => PixelCores.verde,
      CodingStepStatus.running || CodingStepStatus.reviewing => PixelCores.azul,
      CodingStepStatus.failed => PixelCores.perigo,
      CodingStepStatus.pending => PixelCores.roxo,
    };

String _notaPasso(CodingTaskStep p) => switch (p.status) {
      CodingStepStatus.done => 'feito',
      CodingStepStatus.running => 'agora',
      CodingStepStatus.reviewing => 'revisando',
      CodingStepStatus.failed => p.attempts > 0 ? 'falhou, ${p.attempts} de ${p.maxAttempts}' : 'falhou',
      CodingStepStatus.pending => '',
    };

class _Tarefa extends StatelessWidget {
  const _Tarefa({
    required this.tarefa,
    required this.aberta,
    required this.largo,
    required this.ocupada,
    required this.aoTocar,
    required this.aoAgir,
  });

  final CodingTask tarefa;
  final bool aberta;
  final bool largo;
  final bool ocupada;
  final VoidCallback aoTocar;
  final ValueChanged<_Acao> aoAgir;

  @override
  Widget build(BuildContext context) {
    final t = tarefa;
    final (estado, cor) = _estado(t);
    final passos = [...t.steps]..sort((a, b) => a.seq.compareTo(b.seq));
    final nome = t.objective.split('\n').first.trim();

    final acoes = <(String, _Acao, bool)>[
      if (t.status == CodingTaskStatus.readyToJoin && t.canJoin) ('Juntar', _Acao.juntar, true),
      if (t.status == CodingTaskStatus.awaitingApproval) ('Aprovar na conversa', _Acao.conversa, true),
      if (t.status == CodingTaskStatus.blocked) ('Tentar de novo', _Acao.retomar, true),
      if (t.status == CodingTaskStatus.running) ('Parar', _Acao.cancelar, false),
      if (t.canCancel && t.status != CodingTaskStatus.running) ('Cancelar', _Acao.cancelar, false),
      if (t.status == CodingTaskStatus.readyToJoin || t.status == CodingTaskStatus.blocked) ('Cancelar', _Acao.cancelar, false),
      if (t.status == CodingTaskStatus.running || t.status == CodingTaskStatus.blocked || t.status == CodingTaskStatus.awaitingApproval)
        ('Modelo', _Acao.modelo, false),
      ('Detalhes', _Acao.detalhes, false),
    ];
    // Sem repetir "Cancelar".
    final vistos = <String>{};
    final unicas = [for (final a in acoes) if (vistos.add(a.$1)) a];

    return Material(
      color: aberta ? (largo ? PixelCores.destaque : PixelCores.fundoItem) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: aoTocar,
            child: Container(
              constraints: const BoxConstraints(minHeight: 66),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nome.isEmpty ? 'Tarefa ${t.taskId}' : nome, maxLines: aberta ? 4 : 2, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 17, altura: 21 / 17)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: Text(estado, style: PixelTexto.corpo(tamanho: 14.5, peso: 700, cor: cor))),
                      for (final p in passos.take(8)) Padding(padding: const EdgeInsets.only(left: 4), child: Container(width: 16, height: 10, color: _corPasso(p.status))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (aberta)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (t.objective.trim().contains('\n'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(t.objective.trim(), style: PixelTexto.corpo(tamanho: 15.5, peso: 500, altura: 22 / 15.5)),
                    ),
                  if ((t.errorMessage ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(t.errorMessage!, style: PixelTexto.corpo(tamanho: 15, cor: PixelCores.perigo)),
                    ),
                  for (final p in passos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(padding: const EdgeInsets.only(top: 5), child: Container(width: 12, height: 12, color: _corPasso(p.status))),
                          const SizedBox(width: 12),
                          Expanded(child: Text(p.title, style: PixelTexto.corpo(tamanho: 16, altura: 22 / 16))),
                          if (_notaPasso(p).isNotEmpty)
                            Padding(padding: const EdgeInsets.only(left: 8), child: Text(_notaPasso(p), style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas))),
                        ],
                      ),
                    ),
                  if ((t.model ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 4),
                      child: Text('Modelo: ${codingModelLabel(t.model)}', style: PixelTexto.corpo(tamanho: 14.5, cor: PixelCores.lilas)),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final (rotulo, acao, principal) in unicas)
                        PixelBotao(
                          rotulo: rotulo,
                          tipo: principal ? PixelBotaoTipo.principal : (acao == _Acao.cancelar ? PixelBotaoTipo.perigo : PixelBotaoTipo.normal),
                          aoTocar: ocupada ? null : () => aoAgir(acao),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
