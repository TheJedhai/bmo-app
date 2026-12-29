import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bmo_app/features/coding/data/coding_providers.dart';
import 'package:bmo_app/features/memories/presentation/memories_modal.dart';

import '../../../core/theme/bmo_theme.dart';
import '../../../core/widgets/bmo_back_button.dart';
import '../../../core/widgets/bmo_frame.dart';
import '../data/agent_message.dart';
import '../data/agent_session.dart';
import '../providers/agent_chat_providers.dart';
import 'agent_input.dart';
import 'agent_message_list.dart';
import 'agent_session_list.dart';
import '../../telinha/telinha_chat_ponte.dart';
import '../../telinha/widgets/pixel_kit.dart';

/// Com `--dart-define=HOME_PIXEL=true` o Chat usa o desenho Pixel do quadro
/// "Chat": topo com olhos, a conversa atual num botão que abre a lista de
/// conversas, Memórias ao lado e a caixa de escrever embaixo.
const bool _pixel = bool.fromEnvironment('HOME_PIXEL', defaultValue: true);

const _kSidebarWidth = 260.0;

/// Nome do projeto no cabeçalho; "Chat" enquanto a lista de projetos não
/// chegou (ou se ela falhar).
/// Switch "Modelo local" do projeto ligado: a conversa roda no Mac.
bool _projectLocal(WidgetRef ref, int? projectId) {
  if (projectId == null) return false;
  final projects = ref.watch(projectsProvider).valueOrNull;
  for (final project in projects ?? const []) {
    if (project.id == projectId) return project.localModel;
  }
  return false;
}

String _projectTitle(WidgetRef ref, int projectId) {
  final projects = ref.watch(projectsProvider).valueOrNull;
  for (final project in projects ?? const []) {
    if (project.id == projectId) return project.name;
  }
  return 'Chat';
}

/// Tela do chat v2: `/chat` (principal) e `/coding/:projectId/chat`
/// (conversas do projeto, dentro da área de Coding).
///
/// [projectId] opcional: `null` = chat principal; `N` = conversas do projeto
/// (a lista e a criação de sessão mandam `project_id` ao servidor).
///
/// Insets de top bar/nav bar vêm do `_AppShell` do router — nada de SafeArea.
class AgentChatScreen extends ConsumerStatefulWidget {
  final int? projectId;

  const AgentChatScreen({super.key, this.projectId});

  @override
  ConsumerState<AgentChatScreen> createState() => _AgentChatScreenState();
}

class _AgentChatScreenState extends ConsumerState<AgentChatScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Versão Pixel no iPhone: lista de conversas aberta no lugar da conversa.
  bool _painel = false;

  /// Abrir direto na conversa do dia: uma tentativa por montagem da tela.
  /// Depois disso, "Nova" (seleção nula) manda.
  bool _autoOpenTried = false;

  void _autoOpenDaily(List<AgentSession>? sessions) {
    if (_autoOpenTried || sessions == null) return;
    _autoOpenTried = true;
    if (ref.read(selectedAgentSessionProvider(null)) != null) return;
    if (sessions.isEmpty) return; // servidor ainda não criou a do dia
    final id = sessions.first.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(selectedAgentSessionProvider(null)) == null) {
        ref.read(selectedAgentSessionProvider(null).notifier).select(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.of(context).size.width < kMobileBreakpoint;
    final projectId = widget.projectId;

    if (projectId == null) {
      _autoOpenDaily(ref.watch(dailyAgentSessionsProvider).valueOrNull);
    }

    if (projectId == null) {
      // Mensagem escrita na Home: manda assim que a conversa estiver aberta.
      ref.watch(mensagemDaHomeProvider);
      ref.watch(selectedAgentSessionProvider(null));
      ref.watch(agentConversationProvider(null));
      WidgetsBinding.instance.addPostFrameCallback((_) => _enviarDaHome());
    }

    if (_pixel) return _buildPixel(isMobile, projectId);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.transparent,
      drawer: isMobile
          ? Drawer(
              backgroundColor: BmoColors.screenBg,
              child: AgentSessionList(
                projectId: projectId,
                onItemTap: () => Navigator.of(context).pop(),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: BmoColors.screenBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: BmoBackButton(
          // Chat de projeto volta para o projeto, não para a dashboard.
          fallbackLocation: projectId == null ? '/' : '/coding/$projectId',
        ),
        title: Text(
          projectId == null ? 'Chat' : _projectTitle(ref, projectId),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.psychology_outlined,
              color: BmoColors.textPrimary,
            ),
            tooltip: 'Memórias',
            onPressed: () => showMemoriesModal(context),
          ),
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.menu, color: BmoColors.textPrimary),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
        ],
      ),
      body: isMobile
          ? _AgentChatBody(projectId: projectId)
          : Row(
              children: [
                SizedBox(
                  width: _kSidebarWidth,
                  child: AgentSessionList(projectId: projectId),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: BmoColors.textMuted,
                ),
                Expanded(child: _AgentChatBody(projectId: projectId)),
              ],
            ),
    );
  }


  /// Envia a mensagem que ficou guardada pela Home, uma vez só, quando a
  /// lista do dia já chegou, a conversa do dia já foi escolhida e o
  /// histórico já carregou.
  void _enviarDaHome() {
    if (!mounted) return;
    final texto = ref.read(mensagemDaHomeProvider);
    if (texto == null || texto.trim().isEmpty) return;
    final dia = ref.read(dailyAgentSessionsProvider);
    if (!dia.hasValue) return;
    final selecionada = ref.read(selectedAgentSessionProvider(null));
    if (selecionada == null && (dia.value ?? const []).isNotEmpty) return;
    final conversa = ref.read(agentConversationProvider(null));
    if (selecionada != null && conversa.sessionId != selecionada) return;
    if (conversa.loadingHistory ||
        conversa.status == AgentConversationStatus.streaming) {
      return;
    }
    ref.read(mensagemDaHomeProvider.notifier).state = null;
    ref.read(agentConversationProvider(null).notifier).send(texto);
  }

  /// Nome da conversa aberta (do dia ou não), para o botão de cima.
  String _tituloAtual(int? projectId) {
    final id = ref.watch(selectedAgentSessionProvider(projectId));
    if (id == null) return 'Nova conversa';
    final listas = [
      if (projectId == null) ...(ref.watch(dailyAgentSessionsProvider).valueOrNull ?? const <AgentSession>[]),
      ...(ref.watch(agentSessionsProvider(projectId)).valueOrNull ?? const <AgentSession>[]),
    ];
    for (final s in listas) {
      if (s.id == id) return s.title;
    }
    return 'Conversa';
  }

  Widget _buildPixel(bool isMobile, int? projectId) {
    final state = ref.watch(agentConversationProvider(projectId));
    final pedidos = state.messages
        .expand((m) => m.parts)
        .whereType<AgentApprovalPart>()
        .where((p) => p.decision == AgentApprovalDecision.pending)
        .length;
    final sub = state.status == AgentConversationStatus.streaming
        ? 'respondendo...'
        : pedidos > 0
            ? '$pedidos ${pedidos == 1 ? 'pedido para você' : 'pedidos para você'}'
            : 'conversa em dia';
    final titulo = projectId == null ? 'Chat' : _projectTitle(ref, projectId);
    final local = _projectLocal(ref, projectId);
    final marcaLocal = Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: PixelCores.verde, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('Local', style: PixelTexto.corpo(tamanho: 14.5, peso: 700, cor: PixelCores.verde)),
    );

    final memorias = PixelBotao(
      rotulo: 'Memórias',
      icone: PixelIcones.coracao,
      aoTocar: () => showMemoriesModal(context),
    );

    final corpo = isMobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        expanded: _painel,
                        child: Material(
                          color: PixelCores.fundoItem,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _painel = !_painel),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _tituloAtual(projectId),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PixelTexto.corpo(tamanho: 15, peso: 700),
                                    ),
                                  ),
                                  const PixelIcone(PixelIcones.setaBaixo, cor: PixelCores.creme, cell: 2),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (local) ...[const SizedBox(width: 8), marcaLocal],
                    const SizedBox(width: 8),
                    memorias,
                  ],
                ),
              ),
              Expanded(
                child: _painel
                    ? AgentSessionList(
                        projectId: projectId,
                        onItemTap: () => setState(() => _painel = false),
                      )
                    : _AgentChatBody(projectId: projectId),
              ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _kSidebarWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: AgentSessionList(projectId: projectId)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Row(children: [memorias, if (local) ...[const SizedBox(width: 8), marcaLocal]]),
                    ),
                  ],
                ),
              ),
              Expanded(child: _AgentChatBody(projectId: projectId)),
            ],
          );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.transparent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelCabecalho(titulo: titulo, sub: sub, desenho: PixelDesenhos.balao),
          Expanded(child: corpo),
        ],
      ),
    );
  }
}

class _AgentChatBody extends ConsumerWidget {
  final int? projectId;

  const _AgentChatBody({required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(agentConversationProvider(projectId));
    final notifier = ref.read(agentConversationProvider(projectId).notifier);

    final streaming =
        state.status == AgentConversationStatus.streaming;
    final connectionLost =
        state.status == AgentConversationStatus.connectionLost;

    return Column(
      children: [
        if (state.loadingHistory)
          const LinearProgressIndicator(
            minHeight: 2,
            color: BmoColors.accentGreen,
          ),
        Expanded(
          child: state.messages.isEmpty
              ? const _EmptyConversation()
              : AgentMessageList(
                  messages: state.messages,
                  streaming: streaming,
                  onApprove: notifier.approve,
                  onDeny: (callId, note) =>
                      notifier.deny(callId, note: note),
                ),
        ),
        if (state.remoteTurn)
          _Banner(
            text: 'BMO respondendo',
            color: BmoColors.accentGreen,
          ),
        if (connectionLost)
          _Banner(
            text: 'conexão perdida, atualizando...',
            color: BmoColors.accentYellow,
          ),
        if (state.refreshFailed)
          _Banner(
            text: 'não foi possível atualizar',
            color: BmoColors.accentRed,
            action: TextButton(
              onPressed: notifier.refreshNow,
              child: const Text('tentar de novo'),
            ),
          ),
        if (state.historyFailed)
          _Banner(
            text: 'Não consegui carregar a conversa. Tentar de novo?',
            color: BmoColors.accentRed,
            action: TextButton(
              onPressed: notifier.retryLoad,
              child: const Text('Recarregar'),
            ),
          ),
        if (state.error != null)
          _Banner(text: state.error!, color: BmoColors.accentRed),
        if (!_pixel)
          Divider(
            color: BmoColors.textMuted.withValues(alpha: 0.2),
            height: 1,
            thickness: 1,
          ),
        Padding(
          padding: _pixel ? const EdgeInsets.fromLTRB(16, 8, 16, 16) : const EdgeInsets.all(12),
          child: AgentInput(
            isStreaming: streaming,
            enabled: !streaming && !state.loadingHistory,
            draft: state.restoreDraft,
            conversationKey: ref.watch(selectedAgentSessionProvider(projectId)),
            onSend: notifier.send,
            onCancel: notifier.cancel,
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  final String text;
  final Color color;
  final Widget? action;

  const _Banner({required this.text, required this.color, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: color.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: color),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '💬',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'fala com o BMO',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: BmoColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
