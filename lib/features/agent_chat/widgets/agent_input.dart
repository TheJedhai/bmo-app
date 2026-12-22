import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/bmo_theme.dart';
import '../providers/voice_input_provider.dart';
import 'voice_input_bar.dart';

/// Composer do chat v2: mesma base do chat v1, mais `enabled` (histórico
/// carregando), `hintText` e a fala.
///
/// Campo vazio mostra o microfone; com texto, o enviar.
class AgentInput extends ConsumerStatefulWidget {
  final bool isStreaming;
  final bool enabled;
  final String hintText;
  final void Function(String text) onSend;
  final VoidCallback onCancel;

  /// Texto devolvido pelo notifier (envio que falhou); preenche o campo.
  final String? draft;

  /// Conversa aberta. Se ela muda enquanto o áudio vira texto, o texto fica no
  /// campo em vez de ir para a conversa errada.
  final Object? conversationKey;

  const AgentInput({
    super.key,
    required this.isStreaming,
    required this.onSend,
    required this.onCancel,
    this.enabled = true,
    this.hintText = 'fala com o BMO...',
    this.draft,
    this.conversationKey,
  });

  @override
  ConsumerState<AgentInput> createState() => _AgentInputState();
}

class _AgentInputState extends ConsumerState<AgentInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void didUpdateWidget(AgentInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final draft = widget.draft;
    if (draft != null && draft != oldWidget.draft) {
      _controller.text = draft;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSend(text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  /// Destino do texto falado, preso à conversa em que a fala começou.
  VoiceTextCallback _voiceTarget() {
    final conversation = widget.conversationKey;
    return (text, {required complete}) {
      if (!mounted) return;
      final send = complete &&
          widget.enabled &&
          !widget.isStreaming &&
          conversation == widget.conversationKey &&
          _controller.text.trim().isEmpty;
      if (send) {
        widget.onSend(text);
        return;
      }
      final before = _controller.text.trimRight();
      _controller.text = before.isEmpty ? text : '$before $text';
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    };
  }

  void _startVoice() {
    if (widget.isStreaming || !widget.enabled) return;
    _focusNode.unfocus();
    ref.read(voiceInputProvider.notifier).start(_voiceTarget());
  }

  void _retryVoice() =>
      ref.read(voiceInputProvider.notifier).retry(_voiceTarget());

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    if (widget.isStreaming || !widget.enabled) return KeyEventResult.handled;
    _handleSend();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disabled = widget.isStreaming || !widget.enabled;
    final phase = ref.watch(voiceInputProvider.select((voice) => voice.phase));
    final (error, canRetry) = ref.watch(
      voiceInputProvider.select((voice) => (voice.error, voice.canRetry)),
    );
    final speaking = phase != VoiceInputPhase.idle;

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: speaking
              ? const VoiceInputBar()
              : ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 140),
            child: Focus(
              onKeyEvent: _onKey,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: !disabled,
                minLines: 1,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: disabled ? BmoColors.textMuted : BmoColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: BmoColors.textMuted,
                  ),
                  filled: true,
                  fillColor: BmoColors.screenBgElevated,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: BmoColors.textMuted, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: BmoColors.accentGreen,
                      width: 1.5,
                    ),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: BmoColors.textMuted.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => speaking
              ? _ActionButton.send(
                  onPressed: phase == VoiceInputPhase.recording
                      ? ref.read(voiceInputProvider.notifier).finish
                      : null,
                )
              : widget.isStreaming
                  ? _ActionButton.stop(onPressed: widget.onCancel)
                  : value.text.trim().isEmpty
                      ? _ActionButton.speak(
                          onPressed: widget.enabled ? _startVoice : null,
                        )
                      : _ActionButton.send(
                          onPressed: widget.enabled ? _handleSend : null,
                        ),
        ),
      ],
    );
    if (error == null) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VoiceErrorStrip(
          message: error,
          onRetry: canRetry && !disabled ? _retryVoice : null,
          onDismiss: ref.read(voiceInputProvider.notifier).cancel,
        ),
        row,
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  const _ActionButton.send({required this.onPressed})
      : icon = Icons.arrow_upward,
        tooltip = 'enviar',
        color = BmoColors.accentGreen;

  const _ActionButton.speak({required this.onPressed})
      : icon = Icons.mic,
        tooltip = 'falar',
        color = BmoColors.accentGreen;

  const _ActionButton.stop({required this.onPressed})
      : icon = Icons.stop,
        tooltip = 'parar',
        color = BmoColors.accentYellow;

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null ? BmoColors.textMuted : this.color;
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Color.lerp(color, Colors.black, 0.2)!,
          width: 1,
        ),
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: const Color(0xFF0F1115)),
        onPressed: onPressed,
      ),
    );
  }
}
