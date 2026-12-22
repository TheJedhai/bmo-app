import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Abre e solta o microfone; devolve o erro do navegador, ou `null` se abriu.
///
/// O `startStream` do `record` 6 nunca volta quando o microfone é negado ou
/// não existe, e a tela ficaria presa. Aqui o erro aparece antes.
Future<String?> browserMicError() async {
  try {
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
    return null;
  } catch (error) {
    return '$error';
  }
}
