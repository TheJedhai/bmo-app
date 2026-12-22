import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'mic_check_stub.dart' if (dart.library.js_interop) 'mic_check_web.dart';
import 'voice_audio.dart';

/// Por que a gravação não começou.
enum VoiceCaptureError { denied, noMicrophone, failed }

class VoiceCaptureException implements Exception {
  final VoiceCaptureError reason;

  const VoiceCaptureException(this.reason);

  @override
  String toString() => 'VoiceCaptureException($reason)';
}

/// Com o microfone já conferido, abrir leva bem menos que isso.
const Duration _kOpenTimeout = Duration(seconds: 8);

/// Microfone do aparelho. Interface para os testes não tocarem em áudio real.
abstract class VoiceRecorder {
  /// Começa a gravar (pedindo permissão se precisar) e devolve o PCM 16 bits
  /// mono em [kVoiceSampleRate].
  ///
  /// O stream fecha no [stop] ou quando o aparelho corta a gravação (ligação,
  /// fone desconectado). Lança [VoiceCaptureException].
  Future<Stream<Uint8List>> start();

  Future<void> stop();

  Future<void> dispose();
}

/// Implementação com o pacote `record` (web por AudioWorklet, iOS nativo).
class DeviceVoiceRecorder implements VoiceRecorder {
  AudioRecorder? _recorder;
  StreamController<Uint8List>? _output;
  StreamSubscription<Uint8List>? _audio;
  StreamSubscription<RecordState>? _state;

  // No iOS o tratamento de voz do sistema troca o formato de entrada; lá fica
  // desligado. No navegador é ele que segura ruído e volume baixo.
  static const _config = RecordConfig(
    encoder: AudioEncoder.pcm16bits,
    sampleRate: kVoiceSampleRate,
    numChannels: 1,
    autoGain: kIsWeb,
    noiseSuppress: kIsWeb,
    // Múltiplo de 3 (48 kHz → 16 kHz sem sobra) e de 128 (bloco do navegador).
    streamBufferSize: 1536,
  );

  @override
  Future<Stream<Uint8List>> start() async {
    final recorder = _recorder ??= AudioRecorder();
    try {
      if (kIsWeb) {
        final error = await browserMicError();
        if (error != null) throw VoiceCaptureException(captureErrorFrom(error));
      } else if (!await recorder.hasPermission()) {
        throw const VoiceCaptureException(VoiceCaptureError.denied);
      }
      final audio = await recorder.startStream(_config).timeout(_kOpenTimeout);
      final output = StreamController<Uint8List>();
      _output = output;
      _audio = audio.listen(
        output.add,
        onError: (Object error) {
          debugPrint('gravação interrompida: $error');
          _close();
        },
        onDone: _close,
      );
      _state = recorder.onStateChanged().listen((state) {
        if (state != RecordState.record) _close();
      });
      return output.stream;
    } on VoiceCaptureException {
      rethrow;
    } catch (error) {
      debugPrint('microfone não abriu: $error');
      // Um startStream que travou prende este gravador: o próximo é novo.
      if (error is TimeoutException) _recorder = null;
      throw VoiceCaptureException(captureErrorFrom('$error'));
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _recorder?.stop();
    } catch (error) {
      debugPrint('falha ao parar a gravação: $error');
    }
    _close();
  }

  @override
  Future<void> dispose() async {
    final recorder = _recorder;
    _recorder = null;
    _close();
    try {
      await recorder?.dispose();
    } catch (error) {
      debugPrint('falha ao soltar o microfone: $error');
    }
  }

  void _close() {
    unawaited(_audio?.cancel());
    unawaited(_state?.cancel());
    unawaited(_output?.close());
    _audio = null;
    _state = null;
    _output = null;
  }
}

/// O navegador só diz o motivo no nome do erro (`NotAllowedError`...).
@visibleForTesting
VoiceCaptureError captureErrorFrom(String error) {
  if (error.contains('NotAllowed') || error.contains('PermissionDenied')) {
    return VoiceCaptureError.denied;
  }
  if (error.contains('NotFound') || error.contains('DevicesNotFound')) {
    return VoiceCaptureError.noMicrophone;
  }
  return VoiceCaptureError.failed;
}
