import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../coding/data/coding_client.dart';
import '../../coding/data/coding_providers.dart';
import '../../coding/data/models/coding_project.dart';
import '../../coding/presentation/widgets/project_form_dialog.dart';
import '../widgets/pixel_kit.dart';
import 'coding_loop_painel.dart';

/// Coding no estilo Pixel: fichas de projeto e, para o projeto escolhido, o
/// campo para pedir uma tarefa e a lista das tarefas. Toda tarefa roda em
/// loop: o modelo local faz e a DeepSeek confere no fim (rework de
/// 30/12/2026; o pedido pela conversa e a lista antiga saíram daqui).
class PixelCodingScreen extends ConsumerStatefulWidget {
  const PixelCodingScreen({super.key});

  @override
  ConsumerState<PixelCodingScreen> createState() => _PixelCodingScreenState();
}

class _PixelCodingScreenState extends ConsumerState<PixelCodingScreen> {
  int? _projeto;
  int _andando = 0;

  @override
  Widget build(BuildContext context) {
    final largo = pixelLargo(context);
    final projetosAsync = ref.watch(projectsProvider);
    final projetos = projetosAsync.valueOrNull ?? const <CodingProject>[];
    final projeto = projetos.where((p) => p.id == _projeto).firstOrNull ?? projetos.firstOrNull;
    final sub = projeto == null
        ? (projetosAsync.isLoading ? 'abrindo os projetos...' : 'Nenhum projeto ainda')
        : _andando > 0
            ? '$_andando ${_andando == 1 ? 'tarefa andando' : 'tarefas andando'}'
            : projeto.name;

    void escolher(CodingProject p) => setState(() {
          _projeto = p.id;
          _andando = 0;
        });

    final Widget conteudo;
    if (projetosAsync.hasError && projetos.isEmpty) {
      conteudo = PixelAviso('Não consegui abrir os projetos.', acao: () => ref.read(projectsProvider.notifier).refresh());
    } else if (projeto == null) {
      conteudo = PixelAviso(projetosAsync.isLoading ? 'Abrindo os projetos...' : 'Crie um projeto para começar a programar.');
    } else {
      conteudo = CodingLoopPainel(
        key: ValueKey('loop-${projeto.id}'),
        projectId: projeto.id,
        aoMudar: (n) {
          if (mounted && n != _andando) setState(() => _andando = n);
        },
      );
    }

    final regras = PixelBotao(
      rotulo: 'Configurações',
      icone: PixelIcones.filtro,
      aoTocar: projeto == null ? null : () => context.go('/coding/${projeto.id}/settings'),
    );
    final novo = PixelBotao(rotulo: 'Novo projeto', icone: PixelIcones.mais, aoTocar: _novoProjeto);
    // Excluir o projeto escolhido. Só apaga do BMO, nada no disco.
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
                        Wrap(spacing: 10, runSpacing: 10, children: [regras, excluir]),
                        const SizedBox(height: 14),
                        conteudo,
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
              conteudo,
              if (projeto != null) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 10, runSpacing: 10, children: [regras, excluir]),
              ],
            ],
          ),
        ),
      ],
    );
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
}
