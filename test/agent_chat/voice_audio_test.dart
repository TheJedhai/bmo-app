// WAV e volume do áudio gravado no chat.

import 'dart:typed_data';

import 'package:bmo_app/features/agent_chat/data/voice_audio.dart';
import 'package:bmo_app/features/agent_chat/data/voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pcm(int samples, int value) {
  final data = ByteData(samples * 2);
  for (var i = 0; i < samples; i++) {
    data.setInt16(i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  test('WAV mono de 16 kHz, 16 bits, com os pedaços em ordem', () {
    final wav = pcmToWav([_pcm(2, 1), _pcm(3, -2)]);
    final data = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(data.getUint32(4, Endian.little), wav.length - 8);
    expect(String.fromCharCodes(wav.sublist(8, 16)), 'WAVEfmt ');
    expect(data.getUint16(20, Endian.little), 1);
    expect(data.getUint16(22, Endian.little), 1);
    expect(data.getUint32(24, Endian.little), 16000);
    expect(data.getUint32(28, Endian.little), 32000);
    expect(data.getUint16(34, Endian.little), 16);
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(data.getUint32(40, Endian.little), 10);
    expect(
      [for (var i = 44; i < 54; i += 2) data.getInt16(i, Endian.little)],
      [1, 1, -2, -2, -2],
    );
  });

  test('byte solto no fim é cortado', () {
    final wav = pcmToWav([_pcm(2, 7), Uint8List(1)]);
    expect(wav.length, 48);
    expect(ByteData.sublistView(wav).getUint32(40, Endian.little), 4);
  });

  test('duração e volume', () {
    expect(pcmSeconds(32000), 1);
    expect(pcmLevel(Uint8List(0)), 0);
    expect(pcmLevel(_pcm(100, 0)), 0);
    expect(pcmLevel(_pcm(100, 32767)), 1);
    final voice = pcmLevel(_pcm(100, 2000));
    expect(voice, inInclusiveRange(0.4, 0.8));
    // Pedaço que não começa em endereço par (visão de um buffer maior).
    final shifted = Uint8List.sublistView(
      Uint8List.fromList([0, ..._pcm(100, 2000)]),
      1,
    );
    expect(pcmLevel(shifted), closeTo(voice, 1e-9));
  });

  test('motivo do erro do navegador', () {
    expect(captureErrorFrom('NotAllowedError: Permission denied'),
        VoiceCaptureError.denied);
    expect(captureErrorFrom('NotFoundError: Requested device not found'),
        VoiceCaptureError.noMicrophone);
    expect(captureErrorFrom("TypeError: undefined 'getUserMedia'"),
        VoiceCaptureError.failed);
  });
}
