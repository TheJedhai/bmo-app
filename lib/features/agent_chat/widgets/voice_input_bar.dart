import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/bmo_theme.dart';
import '../providers/voice_input_provider.dart';

/// Segundos finais em que o tempo muda de cor.
const _kWarnSeconds = 15;

/// Ocupa o lugar do campo de texto enquanto o usuário fala.
///
/// Enter envia e Esc cancela, como no campo.
class VoiceInputBar extends ConsumerWidget {
  const VoiceInputBar({super.key});

  KeyEventResult _onKey(WidgetRef ref, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final notifier = ref.read(voiceInputProvider.notifier);
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      notifier.finish();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      notifier.cancel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceInputProvider);
    final recording = state.phase == VoiceInputPhase.recording;
    final muted = Theme.of(context)
        .textTheme
        .bodyMedium
        ?.copyWith(color: BmoColors.textSecondary);

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) => _onKey(ref, event),
      child: Container(
        height: 48,
        padding: const EdgeInsets.only(left: 2, right: 14),
        decoration: BoxDecoration(
          color: BmoColors.screenBgElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: recording ? BmoColors.accentRed : BmoColors.textMuted,
          ),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'cancelar',
              icon: const Icon(Icons.close, color: BmoColors.textSecondary),
              onPressed: ref.read(voiceInputProvider.notifier).cancel,
            ),
            const SizedBox(width: 4),
            ...switch (state.phase) {
              VoiceInputPhase.recording => [
                  _Clock(seconds: state.seconds),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        size: const Size(double.infinity, 28),
                        painter: _LevelsPainter(state.levels),
                      ),
                    ),
                  ),
                ],
              VoiceInputPhase.transcribing => [
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: BmoColors.accentGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text('entendendo...', style: muted)),
                ],
              _ => [Expanded(child: Text('abrindo o microfone...', style: muted))],
            },
          ],
        ),
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  final double seconds;

  const _Clock({required this.seconds});

  @override
  Widget build(BuildContext context) {
    final total = seconds.floor();
    final text = '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
    final ending = seconds >= kVoiceMaxSeconds - _kWarnSeconds;
    return Semantics(
      label: 'gravando, $text',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: BmoColors.accentRed,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ending ? BmoColors.accentYellow : BmoColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Onda do volume: a barra mais nova fica à direita.
class _LevelsPainter extends CustomPainter {
  final List<double> levels;

  const _LevelsPainter(this.levels);

  static const _barWidth = 3.0;
  static const _step = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BmoColors.accentGreen
      ..strokeWidth = _barWidth
      ..strokeCap = StrokeCap.round;
    final middle = size.height / 2;
    var x = size.width - _barWidth;
    for (var i = levels.length - 1; i >= 0 && x >= _barWidth; i--) {
      final half = 1 + levels[i] * (middle - _barWidth);
      canvas.drawLine(Offset(x, middle - half), Offset(x, middle + half), paint);
      x -= _step;
    }
  }

  @override
  bool shouldRepaint(_LevelsPainter old) => old.levels != levels;
}

/// Aviso acima do campo quando a fala não virou texto.
class VoiceErrorStrip extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback onDismiss;

  const VoiceErrorStrip({
    super.key,
    required this.message,
    required this.onDismiss,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: BmoColors.accentRed),
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('tentar de novo'),
            ),
          IconButton(
            tooltip: 'fechar aviso',
            iconSize: 18,
            icon: const Icon(Icons.close, color: BmoColors.textSecondary),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
