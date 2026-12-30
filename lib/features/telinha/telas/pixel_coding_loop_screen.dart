import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../coding/data/coding_providers.dart';
import '../../coding/data/models/coding_loop_task.dart';
import '../widgets/pixel_kit.dart';

/// Coding em loop no estilo Pixel: pedir uma tarefa que o modelo local faz
/// sozinho, item por item, com uma conferência na DeepSeek no fim. Se a
/// DeepSeek reprovar, o que ela pediu volta para o modelo local, até
/// aprovar ou acabar as rodadas.
///
/// Sem gerador de código: lê a lista pelo cliente e atualiza a cada 5 s
/// enquanto alguma tarefa está andando.
class PixelCodingLoopScreen extends ConsumerStatefulWidget {
  const PixelCodingLoopScreen({super.key, required this.projectId});

  final int projectId;

  @override
  ConsumerState<PixelCodingLoopScreen> createState() => _PixelCodingLoopScreenState();
}

class _PixelCodingLoopScreenState extends ConsumerState<PixelCodingLoopScreen> {
  final _objetivo = TextEditingController();
  String _quando = 'agora';
  bool _internet = false;
  int _rodadas = 3;
  bool _enviando = false;

  List<CodingLoopTask>? _tarefas;
  Object? _erro;
  int? _aberta;
  final Set<int> _ocupadas = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _objetivo.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final lista = await ref.read(codingClientProvider).listLoopTasks(projectId: widget.projectId);
      if (!mounted) return;
      setState(() {
        _tarefas = lista;
        _erro = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = e);
    }
    _agendar();
  }

  void _agendar() {
    _timer?.cancel();
    final andando = _tarefas?.any((t) => t.ativa) ?? false;
    if (andando && mounted) {
      _timer = Timer(const Duration(seconds: 5), _carregar);
    }
  }

  Future<void> _pedir() async {
    final texto = _objetivo.text.trim();
    if (texto.isEmpty) {
      pixelAvisoRapido(context, 'Escreva o que a tarefa deve fazer.');
      return;
    }
    setState(() => _enviando = true);
    try {
      final t = await ref.read(codingClientProvider).createLoopTask(
            projectId: widget.projectId,
            objective: texto,
            quando: _quando,
            internet: _internet,
            maxRodadas: _rodadas,
          );
      _objetivo.clear();
      if (mounted) setState(() => _aberta = t.id);
      await _carregar();
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui pedir a tarefa: $e');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _agir(CodingLoopTask t, String acao) async {
    if (acao == 'cancelar' && !await _confirmar('Cancelar a tarefa?', 'O que já foi feito fica no branch ${t.branch ?? ''}.')) return;
    if (acao == 'juntar' && !await _confirmar('Juntar na base?', 'Os commits do branch ${t.branch ?? ''} entram no projeto.')) return;
    if (acao == 'diff') return _verDiff(t);
    setState(() => _ocupadas.add(t.id));
    final c = ref.read(codingClientProvider);
    try {
      switch (acao) {
        case 'cancelar':
          await c.cancelLoopTask(t.id);
        case 'juntar':
          await c.mergeLoopTask(t.id);
        case 'continuar':
          await c.continueLoopTask(t.id);
      }
      await _carregar();
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não deu: $e');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(t.id));
    }
  }

  Future<bool> _confirmar(String titulo, String texto) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        title: Text(titulo, style: PixelTexto.corpo(tamanho: 18, peso: 700)),
        content: Text(texto, style: PixelTexto.corpo(tamanho: 15, peso: 500)),
        actions: [
          PixelBotao(rotulo: 'Voltar', tipo: PixelBotaoTipo.solto, aoTocar: () => Navigator.pop(ctx, false)),
          PixelBotao(rotulo: 'Sim', tipo: PixelBotaoTipo.principal, aoTocar: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _verDiff(CodingLoopTask t) async {
    Map<String, dynamic> d;
    try {
      d = await ref.read(codingClientProvider).loopTaskDiff(t.id);
    } catch (e) {
      if (mounted) pixelAvisoRapido(context, 'Não consegui abrir as mudanças: $e');
      return;
    }
    if (!mounted) return;
    final stat = (d['stat'] as String? ?? '').trim();
    final diff = (d['diff'] as String? ?? '').trim();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PixelCores.fundoItem,
        title: Text('Mudanças', style: PixelTexto.corpo(tamanho: 18, peso: 700)),
        content: SizedBox(
          width: 700,
          child: SingleChildScrollView(
            child: SelectableText(
              diff.isEmpty ? 'Nada mudou ainda.' : '$stat\n\n$diff',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: PixelCores.creme),
            ),
          ),
        ),
        actions: [PixelBotao(rotulo: 'Fechar', aoTocar: () => Navigator.pop(ctx))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final largo = pixelLargo(context);
    final tarefas = _tarefas ?? const <CodingLoopTask>[];
    final andando = tarefas.where((t) => t.ativa).length;
    final sub = _tarefas == null
        ? 'abrindo...'
        : andando > 0
            ? '$andando ${andando == 1 ? 'tarefa andando' : 'tarefas andando'}'
            : 'modelo local, DeepSeek confere no fim';

    final corpo = <Widget>[
      _formulario(),
      const SizedBox(height: 18),
      if (_erro != null && _tarefas == null)
        PixelAviso('Não consegui abrir as tarefas.', acao: _carregar)
      else if (_tarefas == null)
        const PixelAviso('Carregando as tarefas...')
      else if (tarefas.isEmpty)
        const PixelAviso('Nenhuma tarefa em loop neste projeto ainda.')
      else
        for (final t in tarefas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Tarefa(
              tarefa: t,
              aberta: _aberta == t.id,
              ocupada: _ocupadas.contains(t.id),
              aoTocar: () => setState(() => _aberta = _aberta == t.id ? null : t.id),
              aoAgir: (a) => _agir(t, a),
            ),
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelCabecalho(
          titulo: 'Em loop',
          sub: sub,
          desenho: PixelDesenhos.monitor,
          direita: PixelBotao(rotulo: 'Voltar', icone: PixelIcones.setaEsq, tipo: PixelBotaoTipo.solto, aoTocar: () => context.go('/coding')),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _carregar,
            child: ListView(
              padding: largo ? const EdgeInsets.fromLTRB(40, 14, 40, 30) : const EdgeInsets.fromLTRB(16, 6, 16, 16),
              children: corpo,
            ),
          ),
        ),
      ],
    );
  }

  Widget _formulario() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(color: PixelCores.fundoItem, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nova tarefa', style: PixelTexto.corpo(tamanho: 17.5, peso: 700)),
          const SizedBox(height: 8),
          TextField(
            controller: _objetivo,
            minLines: 2,
            maxLines: 6,
            style: PixelTexto.corpo(tamanho: 16),
            cursorColor: PixelCores.amareloTexto,
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: 'O que deve ficar pronto. Ex.: endpoint que lista hábitos da semana, com teste.',
              hintStyle: PixelTexto.corpo(tamanho: 16, peso: 500, cor: PixelCores.lilas),
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: PixelCores.destaque),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Quando', style: PixelTexto.corpo(tamanho: 15)),
              PixelFicha(rotulo: 'Agora', ligada: _quando == 'agora', aoTocar: () => setState(() => _quando = 'agora')),
              PixelFicha(rotulo: 'À noite', ligada: _quando == 'noite', aoTocar: () => setState(() => _quando = 'noite')),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Rodadas da DeepSeek', style: PixelTexto.corpo(tamanho: 15)),
              for (final n in const [1, 2, 3, 5])
                PixelFicha(rotulo: '$n', ligada: _rodadas == n, aoTocar: () => setState(() => _rodadas = n)),
            ],
          ),
          Row(
            children: [
              Expanded(child: Text('Internet nos comandos', style: PixelTexto.corpo(tamanho: 15))),
              Switch(
                value: _internet,
                activeTrackColor: PixelCores.verde,
                onChanged: (v) => setState(() => _internet = v),
              ),
            ],
          ),
          const SizedBox(height: 6),
          PixelBotao(
            rotulo: _enviando ? 'Pedindo...' : 'Começar',
            icone: PixelIcones.enviar,
            tipo: PixelBotaoTipo.principal,
            aoTocar: _enviando ? null : _pedir,
          ),
        ],
      ),
    );
  }
}

class _Tarefa extends StatelessWidget {
  const _Tarefa({
    required this.tarefa,
    required this.aberta,
    required this.ocupada,
    required this.aoTocar,
    required this.aoAgir,
  });

  final CodingLoopTask tarefa;
  final bool aberta;
  final bool ocupada;
  final VoidCallback aoTocar;
  final void Function(String acao) aoAgir;

  Color get _corEstado => switch (tarefa.status) {
        'pronta' || 'juntada' => PixelCores.verde,
        'travada' => PixelCores.amareloTexto,
        'cancelada' => PixelCores.lilas,
        _ => PixelCores.azul,
      };

  @override
  Widget build(BuildContext context) {
    final t = tarefa;
    final total = t.itens.length;
    final linhaEstado = [
      codingLoopStatusLabel(t.status),
      if (total > 0) '${t.itensFeitos}/$total itens',
      'rodada ${t.rodada} de ${t.maxRodadas}',
      if (t.custoUsd > 0) 'US\$ ${t.custoUsd.toStringAsFixed(4)}',
    ].join(' · ');

    return Material(
      color: aberta ? PixelCores.destaque : PixelCores.fundoItem,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.objective, maxLines: aberta ? null : 2, overflow: aberta ? null : TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 16.5, peso: 700)),
              const SizedBox(height: 4),
              Text(linhaEstado, style: PixelTexto.corpo(tamanho: 14, peso: 600, cor: _corEstado)),
              if (t.esperando != null) ...[
                const SizedBox(height: 3),
                Text(_textoEspera(t.esperando!), style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
              ] else if (t.ultimoEvento != null && t.ativa) ...[
                const SizedBox(height: 3),
                Text(t.ultimoEvento!, maxLines: 2, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
              ],
              if (aberta) ..._detalhes(context),
            ],
          ),
        ),
      ),
    );
  }

  String _textoEspera(String e) => switch (e) {
        'noite' => 'Esperando a janela da noite para abrir o modelo local.',
        'motor' => 'Esperando o modelo local abrir ou ficar livre.',
        _ => 'Esperando o modelo local ($e).',
      };

  List<Widget> _detalhes(BuildContext context) {
    final t = tarefa;
    final rev = t.revisao;
    return [
      if (t.branch != null) ...[
        const SizedBox(height: 6),
        Text('Branch ${t.branch}', style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
      ],
      if (t.erro != null && t.erro!.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(t.erro!, style: PixelTexto.corpo(tamanho: 14.5, peso: 600, cor: PixelCores.perigo)),
      ],
      if (t.itens.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('Itens', style: PixelTexto.corpo(tamanho: 15.5, peso: 700)),
        const SizedBox(height: 4),
        for (final i in t.itens)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_marca(i.status)} ${i.titulo}${i.origem == 'deepseek' ? ' (pedido da DeepSeek)' : ''}',
                  style: PixelTexto.corpo(tamanho: 14.5, peso: 600, cor: i.status == 'travado' ? PixelCores.perigo : PixelCores.creme),
                ),
                if ((i.status == 'travado' ? i.motivo : i.resumo) case final txt? when txt.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 20, top: 2),
                    child: Text(txt, maxLines: 3, overflow: TextOverflow.ellipsis, style: PixelTexto.corpo(tamanho: 13.5, peso: 500, cor: PixelCores.lilas)),
                  ),
              ],
            ),
          ),
      ],
      if (rev != null) ...[
        const SizedBox(height: 10),
        Text(rev.aprovado ? 'DeepSeek aprovou' : 'DeepSeek reprovou', style: PixelTexto.corpo(tamanho: 15.5, peso: 700, cor: rev.aprovado ? PixelCores.verde : PixelCores.amareloTexto)),
        if (rev.resumo.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(rev.resumo, style: PixelTexto.corpo(tamanho: 14.5, peso: 500)),
        ],
        for (final p in rev.oQueFazer)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('- $p', style: PixelTexto.corpo(tamanho: 14, peso: 500, cor: PixelCores.lilas)),
          ),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (t.podeJuntar) PixelBotao(rotulo: 'Juntar', icone: PixelIcones.tique, tipo: PixelBotaoTipo.principal, aoTocar: ocupada ? null : () => aoAgir('juntar')),
          if (t.podeContinuar) PixelBotao(rotulo: 'Mais 2 rodadas', tipo: PixelBotaoTipo.amarelo, aoTocar: ocupada ? null : () => aoAgir('continuar')),
          PixelBotao(rotulo: 'Ver mudanças', aoTocar: ocupada ? null : () => aoAgir('diff')),
          if (t.podeCancelar || t.podeContinuar || t.podeJuntar)
            PixelBotao(rotulo: 'Cancelar', tipo: PixelBotaoTipo.perigo, aoTocar: ocupada ? null : () => aoAgir('cancelar')),
        ],
      ),
    ];
  }

  String _marca(String status) => switch (status) {
        'feito' => '[ok]',
        'travado' => '[x]',
        'fazendo' => '[..]',
        _ => '[ ]',
      };
}
