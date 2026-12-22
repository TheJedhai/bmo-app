import 'dart:async';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/identity/identity_state.dart';
import '../data/agent_chat_client.dart';
import '../data/voice_audio.dart';
import '../data/voice_recorder.dart';
import 'agent_chat_providers.dart';

part 'voice_input_provider.g.dart';

/// Limite do servidor (2 minutos).
const int kVoiceMaxSeconds = 120;

/// Barras da onda guardadas para a tela.
const int kVoiceLevels = 160;

/// Depois do toque em enviar, ainda escuta um pouco: o fim da última palavra
/// vem num pedaço de áudio que não tinha chegado.
const Duration kVoiceTail = Duration(milliseconds: 250);

/// Sem nenhum áudio nesse prazo, o microfone não está funcionando.
const Duration kVoiceFirstAudioTimeout = Duration(seconds: 6);

/// Passa do tempo que o servidor espera a transcrição (60 s), para o erro
/// dele chegar.
const Duration kVoiceRequestTimeout = Duration(seconds: 90);

enum VoiceInputPhase { idle, starting, recording, transcribing }

class VoiceInputState {
  final VoiceInputPhase phase;
  final double seconds;

  /// Volumes recentes (0 a 1), do mais antigo para o mais novo.
  final List<double> levels;
  final String? error;

  /// O áudio continua guardado e dá para tentar de novo sem falar outra vez.
  final bool canRetry;

  const VoiceInputState({
    this.phase = VoiceInputPhase.idle,
    this.seconds = 0,
    this.levels = const [],
    this.error,
    this.canRetry = false,
  });

  bool get active => phase != VoiceInputPhase.idle;
}

/// Texto pronto. [complete] é `false` quando a gravação foi cortada (limite de
/// tempo, ligação): o texto deve ser conferido antes de enviar.
typedef VoiceTextCallback = void Function(String text, {required bool complete});

@riverpod
VoiceRecorder voiceRecorder(VoiceRecorderRef ref) {
  final recorder = DeviceVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
}

/// Fala no chat: grava, manda transcrever e entrega o texto.
///
/// Trocar de perfil ou sair da tela descarta a gravação e solta o microfone.
@riverpod
class VoiceInput extends _$VoiceInput {
  late VoiceRecorder _recorder;
  final List<Uint8List> _chunks = [];
  int _bytes = 0;
  StreamSubscription<Uint8List>? _audio;
  Timer? _firstAudio;
  VoiceTextCallback? _onText;
  Uint8List? _pending;
  bool _pendingComplete = true;

  /// Cada gravação tem um número; resposta de uma cancelada é ignorada.
  int _take = 0;

  @override
  VoiceInputState build() {
    ref.watch(currentUserIdProvider);
    _recorder = ref.watch(voiceRecorderProvider);
    final recorder = _recorder;
    ref.onDispose(() {
      _take++;
      _dropAudio();
      _pending = null;
      unawaited(recorder.stop());
    });
    return const VoiceInputState();
  }

  Future<void> start(VoiceTextCallback onText) async {
    if (state.active) return;
    final take = ++_take;
    _onText = onText;
    _pending = null;
    _dropAudio();
    state = const VoiceInputState(phase: VoiceInputPhase.starting);

    final Stream<Uint8List> stream;
    try {
      stream = await _recorder.start();
    } on VoiceCaptureException catch (error) {
      if (take == _take) _fail(_captureMessage(error.reason));
      return;
    }
    if (take != _take) {
      // Cancelou enquanto o aparelho perguntava da permissão.
      if (!state.active) await _recorder.stop();
      return;
    }

    _firstAudio = Timer(kVoiceFirstAudioTimeout, () {
      if (take != _take || _bytes > 0) return;
      _take++;
      _dropAudio();
      unawaited(_recorder.stop());
      _fail('Não chegou som do microfone. Confere se ele está ligado.');
    });
    _audio = stream.listen(
      (chunk) => _onAudio(take, chunk),
      onDone: () => _finish(take, complete: false),
    );
  }

  void _onAudio(int take, Uint8List chunk) {
    if (take != _take || chunk.isEmpty) return;
    _firstAudio?.cancel();
    _chunks.add(chunk);
    _bytes += chunk.length;
    // Depois do toque em enviar o rabo ainda é guardado, sem mexer na tela.
    if (state.phase == VoiceInputPhase.transcribing) return;
    final levels = [...state.levels, pcmLevel(chunk)];
    state = VoiceInputState(
      phase: VoiceInputPhase.recording,
      seconds: pcmSeconds(_bytes),
      levels: levels.length > kVoiceLevels
          ? levels.sublist(levels.length - kVoiceLevels)
          : levels,
    );
    if (state.seconds >= kVoiceMaxSeconds - 1) {
      unawaited(_finish(take, complete: false));
    }
  }

  /// Terminou de falar: transcreve e entrega o texto.
  Future<void> finish() => _finish(_take, complete: true);

  Future<void> _finish(int take, {required bool complete}) async {
    if (take != _take || state.phase != VoiceInputPhase.recording) {
      // Fechou sem mandar nada: o aparelho cortou antes do primeiro som.
      if (take == _take && state.phase == VoiceInputPhase.starting) {
        _take++;
        _dropAudio();
        _fail('A gravação parou sozinha. Tenta de novo.');
      }
      return;
    }
    state = VoiceInputState(
      phase: VoiceInputPhase.transcribing,
      seconds: state.seconds,
    );
    if (complete) await Future<void>.delayed(kVoiceTail);
    if (take != _take) return;
    await _recorder.stop();
    if (take != _take) return;
    final wav = pcmToWav(_chunks);
    _dropAudio();
    await _transcribe(take, wav, complete);
  }

  Future<void> _transcribe(int take, Uint8List wav, bool complete) async {
    try {
      final text = await ref
          .read(agentChatClientProvider)
          .transcribe(wav)
          .timeout(kVoiceRequestTimeout);
      if (take != _take) return;
      state = const VoiceInputState();
      _onText?.call(text, complete: complete);
    } catch (error) {
      if (take != _take) return;
      final code = error is AgentChatException ? error.errorCode : '';
      final badAudio = _badAudio.contains(code);
      if (!badAudio) {
        _pending = wav;
        _pendingComplete = complete;
      }
      _fail(_requestMessage(error), canRetry: !badAudio);
    }
  }

  /// Manda de novo o áudio que não foi transcrito.
  Future<void> retry(VoiceTextCallback onText) async {
    final wav = _pending;
    if (wav == null || state.active) return;
    _pending = null;
    _onText = onText;
    state = VoiceInputState(
      phase: VoiceInputPhase.transcribing,
      seconds: pcmSeconds(wav.length - 44),
    );
    await _transcribe(++_take, wav, _pendingComplete);
  }

  /// Joga fora a gravação, a transcrição em andamento ou o aviso de erro.
  Future<void> cancel() async {
    final phase = state.phase;
    _take++;
    _pending = null;
    _dropAudio();
    state = const VoiceInputState();
    if (phase != VoiceInputPhase.idle) await _recorder.stop();
  }

  void _dropAudio() {
    _firstAudio?.cancel();
    unawaited(_audio?.cancel());
    _audio = null;
    _chunks.clear();
    _bytes = 0;
  }

  void _fail(String message, {bool canRetry = false}) {
    state = VoiceInputState(error: message, canRetry: canRetry);
  }
}

const _badAudio = {'no_speech', 'invalid_audio', 'audio_too_long'};
const _serverMessages = {
  ..._badAudio,
  'voice_unavailable',
  'transcription_timeout',
  'transcription_failed',
};

String _captureMessage(VoiceCaptureError reason) => switch (reason) {
      VoiceCaptureError.denied =>
        'O microfone está bloqueado. Libere nas permissões do BMO.',
      VoiceCaptureError.noMicrophone => 'Não achei um microfone neste aparelho.',
      VoiceCaptureError.failed => 'Não consegui abrir o microfone.',
    };

String _requestMessage(Object error) {
  if (error is AgentChatException) {
    return _serverMessages.contains(error.errorCode)
        ? error.message
        : 'Não consegui transcrever o áudio.';
  }
  return 'Não consegui falar com o servidor.';
}
