import 'dart:math' as math;
import 'dart:typed_data';

/// Formato combinado com o servidor: PCM 16 bits, mono, 16 kHz.
const int kVoiceSampleRate = 16000;
const int _kBytesPerSample = 2;

/// Duração do PCM em segundos.
double pcmSeconds(int byteLength) =>
    byteLength / (_kBytesPerSample * kVoiceSampleRate);

/// Embrulha PCM 16 bits mono num WAV (cabeçalho de 44 bytes).
Uint8List pcmToWav(List<Uint8List> chunks) {
  final total = chunks.fold<int>(0, (sum, chunk) => sum + chunk.length);
  final length = total - total % _kBytesPerSample;
  final wav = Uint8List(44 + length);
  final header = ByteData.sublistView(wav);

  void tag(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      wav[offset + i] = text.codeUnitAt(i);
    }
  }

  tag(0, 'RIFF');
  header.setUint32(4, 36 + length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // mono
  header.setUint32(24, kVoiceSampleRate, Endian.little);
  header.setUint32(28, kVoiceSampleRate * _kBytesPerSample, Endian.little);
  header.setUint16(32, _kBytesPerSample, Endian.little);
  header.setUint16(34, 8 * _kBytesPerSample, Endian.little);
  tag(36, 'data');
  header.setUint32(40, length, Endian.little);

  var offset = 44;
  for (final chunk in chunks) {
    final take = math.min(chunk.length, wav.length - offset);
    wav.setRange(offset, offset + take, chunk);
    offset += take;
  }
  return wav;
}

/// Volume de um pedaço, de 0 a 1, para o desenho da onda.
///
/// Escala em dB: -50 dBFS (sala quieta) vira 0 e -10 dBFS (voz alta) vira 1.
double pcmLevel(Uint8List chunk) {
  final samples = chunk.length ~/ _kBytesPerSample;
  if (samples == 0) return 0;
  final data = ByteData.sublistView(chunk);
  var sum = 0.0;
  for (var i = 0; i < samples; i++) {
    final value = data.getInt16(i * _kBytesPerSample, Endian.little) / 32768.0;
    sum += value * value;
  }
  final rms = math.sqrt(sum / samples);
  if (rms <= 0) return 0;
  final db = 20 * math.log(rms) / math.ln10;
  return ((db + 50) / 40).clamp(0.0, 1.0);
}
