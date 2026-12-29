import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/bmo_theme.dart';
import '../../../core/widgets/bmo_frame.dart';
import '../data/agent_message.dart';
import 'agent_part_widgets.dart';
import 'chat_avatar.dart';
import 'speech_bubble.dart';

/// Versão Pixel: a fala do BMO fica num balão com a foto de perfil dele, e a
/// sua num balão verde #59B29B com canto de baixo reto.
const bool _pixel = bool.fromEnvironment('HOME_PIXEL', defaultValue: true);

class AgentMessageBubble extends StatelessWidget {
  final AgentMessage message;
  final bool streaming;
  final void Function(String callId) onApprove;
  final void Function(String callId, String? note) onDeny;

  const AgentMessageBubble({
    super.key,
    required this.message,
    required this.onApprove,
    required this.onDeny,
    this.streaming = false,
  });

  @override
  Widget build(BuildContext context) {
    if (message.role == AgentRole.system) {
      return _SystemMessage(message: message);
    }

    final width = MediaQuery.of(context).size.width;
    final isMobile = width < kMobileBreakpoint;
    final isUser = message.role == AgentRole.user;

    if (_pixel) {
      // A foto de perfil do BMO (a que o Jedhai escolheu) nas falas dele e a
      // inicial (J) nas suas, como no chat antigo (pedido de 29/12/2026).
      final rosto = ChatAvatar(
        role: isUser ? AgentRole.user : AgentRole.assistant,
        size: isMobile ? 30.0 : 36.0,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final caixa = ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isUser
                    ? math.min((constraints.maxWidth - 46) * .8, isMobile ? 290.0 : 460.0)
                    : math.min((constraints.maxWidth - 46) * .92, 560.0),
              ),
              child: isUser
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      decoration: const BoxDecoration(
                        color: BmoColors.bodyGreen,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                          bottomLeft: Radius.circular(16),
                          bottomRight: Radius.circular(4),
                        ),
                      ),
                      child: SelectableText(
                        message.plainText,
                        style: estiloFalaDoUsuario(Theme.of(context)),
                      ),
                    )
                  // A fala do BMO volta para o balão com rabinho, como no
                  // chat antigo (pedido de 29/12/2026).
                  : SpeechBubble(
                      color: BmoColors.screenBgElevated,
                      borderColor: BmoColors.textMuted.withValues(alpha: 0.35),
                      tailOnLeft: true,
                      child: DefaultTextStyle.merge(
                        style: const TextStyle(fontSize: 17, height: 24 / 17),
                        child: _AssistantParts(
                          message: message,
                          streaming: streaming,
                          onApprove: onApprove,
                          onDeny: onDeny,
                        ),
                      ),
                    ),
            );
            return Row(
              mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: isUser
                  ? [Flexible(child: caixa), const SizedBox(width: 10), rosto]
                  : [rosto, const SizedBox(width: 10), Flexible(child: caixa)],
            );
          },
        ),
      );
    }

    final avatarSize = isMobile ? 30.0 : 36.0;
    final bubbleColor =
        isUser ? BmoColors.bodyGreen : BmoColors.screenBgElevated;
    final borderColor = isUser
        ? Color.lerp(BmoColors.bodyGreen, Colors.white, 0.18)!
        : BmoColors.textMuted.withValues(alpha: 0.35);

    final avatar = ChatAvatar(
      role: isUser ? AgentRole.user : AgentRole.assistant,
      size: avatarSize,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bubble = ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * (isUser ? 0.65 : 0.75),
            ),
            child: SpeechBubble(
              color: bubbleColor,
              borderColor: borderColor,
              tailOnLeft: !isUser,
              child: isUser
                  ? SelectableText(
                      message.plainText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF0F1115),
                          ),
                    )
                  : _AssistantParts(
                      message: message,
                      streaming: streaming,
                      onApprove: onApprove,
                      onDeny: onDeny,
                    ),
            ),
          );

          return Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: isUser
                ? [bubble, const SizedBox(width: 8), avatar]
                : [avatar, const SizedBox(width: 8), bubble],
          );
        },
      ),
    );
  }
}

/// Letra das suas falas no Chat: a MESMA das falas do BMO (o parágrafo do
/// markdown dele, em [buildAgentMarkdownStyle]), só na cor escura que lê bem no
/// balão verde. Antes eram diferentes (pedido de 29/12/2026).
TextStyle? estiloFalaDoUsuario(ThemeData theme) =>
    buildAgentMarkdownStyle(theme).p?.copyWith(color: const Color(0xFF14112F));

/// Mensagem do servidor (`role: "system"`): linhas de evento, sem bolha.
class _SystemMessage extends StatelessWidget {
  final AgentMessage message;

  const _SystemMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final part in message.parts)
            switch (part) {
              AgentEventPart() => AgentEventLine(part: part),
              AgentTextPart() => AgentEventLine(
                  part: AgentEventPart(text: part.text),
                ),
              _ => const SizedBox.shrink(),
            },
        ],
      ),
    );
  }
}

/// Agrupa chips de ferramenta por `name` numa resposta do BMO. A primeira
/// chamada fica na posição em que apareceu e representa o grupo (sem
/// contador); as seguintes somem. Chamadas com cartão de aprovação, ou com
/// estado `awaiting`/`denied`, continuam com chip próprio.
///
/// [parts] pode ser a resposta inteira, inclusive as partes de mensagens
/// assistentes consecutivas do mesmo turno.
List<AgentPart> groupToolChips(List<AgentPart> parts) {
  final approvalCallIds = <String>{
    for (final part in parts)
      if (part is AgentApprovalPart) part.callId,
  };
  bool separate(AgentToolPart tool) =>
      approvalCallIds.contains(tool.callId) ||
      tool.status == AgentToolStatus.awaiting ||
      tool.status == AgentToolStatus.denied;

  final callsByName = <String, List<AgentToolPart>>{};
  for (final part in parts) {
    if (part is AgentToolPart && !separate(part)) {
      callsByName.putIfAbsent(part.name, () => []).add(part);
    }
  }

  final emitted = <String>{};
  final out = <AgentPart>[];
  for (final part in parts) {
    if (part is AgentToolPart && !separate(part)) {
      if (!emitted.add(part.name)) continue;
      final calls = callsByName[part.name]!;
      final status = calls.any((c) => c.status == AgentToolStatus.running)
          ? AgentToolStatus.running
          : calls.any((c) => c.status == AgentToolStatus.ok)
              ? AgentToolStatus.ok
              : AgentToolStatus.failed;
      out.add(part.copyWith(status: status));
    } else {
      out.add(part);
    }
  }
  return out;
}

/// Numa mensagem, o cartão de aprovação vem antes do bloco rico que a
/// ferramenta aprovada gerou. O servidor manda na ordem `tool → rich →
/// approval`; aqui as peças ricas ficam num buffer e são despejadas depois
/// das aprovações contíguas.
List<AgentPart> _orderCards(List<AgentPart> parts) {
  final out = <AgentPart>[];
  final pendingRich = <AgentPart>[];
  for (final part in parts) {
    if (part is AgentRichPart) {
      pendingRich.add(part);
      continue;
    }
    if (part is AgentApprovalPart) {
      out.add(part);
      continue;
    }
    out.addAll(pendingRich);
    pendingRich.clear();
    out.add(part);
  }
  out.addAll(pendingRich);
  return out;
}

class _AssistantParts extends StatelessWidget {
  final AgentMessage message;
  final bool streaming;
  final void Function(String callId) onApprove;
  final void Function(String callId, String? note) onDeny;

  const _AssistantParts({
    required this.message,
    required this.streaming,
    required this.onApprove,
    required this.onDeny,
  });

  @override
  Widget build(BuildContext context) {
    if (message.parts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: BmoColors.accentGreen,
          ),
        ),
      );
    }

    final parts = _orderCards(groupToolChips(message.parts));
    final children = <Widget>[];
    for (var index = 0; index < parts.length; index++) {
      final part = parts[index];
      final isLast = index == parts.length - 1;
      switch (part) {
        case AgentTextPart():
          children.add(AgentTextBlock(text: part.text));
        case AgentEventPart():
          children.add(AgentEventLine(part: part));
        case AgentReasoningPart():
          children.add(
            AgentReasoningBlock(text: part.text, isStreaming: streaming && isLast),
          );
        case AgentToolPart():
          children.add(AgentToolChip(part: part));
        case AgentRichPart():
          children.add(AgentRichBlockView(part: part));
        case AgentApprovalPart():
          children.add(
            AgentApprovalCard(
              part: part,
              onApprove: onApprove,
              onDeny: onDeny,
            ),
          );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}
