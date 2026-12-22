// Fala no chat: gravação, transcrição, cancelamento, erros e destino do texto.
// Nada aqui toca em microfone nem em servidor.

import 'dart:async';
import 'dart:convert';

import 'package:bmo_app/core/events/events_provider.dart';
import 'package:bmo_app/core/identity/identity_state.dart';
import 'package:bmo_app/core/theme/bmo_theme.dart';
import 'package:bmo_app/features/agent_chat/data/agent_chat_client.dart';
import 'package:bmo_app/features/agent_chat/data/voice_recorder.dart';
import 'package:bmo_app/features/agent_chat/providers/agent_chat_providers.dart';
import 'package:bmo_app/features/agent_chat/providers/voice_input_provider.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_input.dart';
import 'package:bmo_app/features/agent_chat/widgets/voice_input_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeRecorder implements VoiceRecorder {
  StreamController<Uint8List>? audio;
  VoiceCaptureError? error;
  Completer<void>? permission;
  int starts = 0;
  int stops = 0;
  bool disposed = false;

  @override
  Future<Stream<Uint8List>> start() async {
    starts++;
    if (permission != null) await permission!.future;
    if (error != null) throw VoiceCaptureException(error!);
    audio = StreamController<Uint8List>();
    return audio!.stream;
  }

  /// Um segundo de áudio por padrão.
  void speak({double seconds = 1, int value = 60}) => audio!.add(
        Uint8List((seconds * 32000).round())
          ..fillRange(0, (seconds * 32000).round(), value),
      );

  @override
  Future<void> stop() async {
    stops++;
    unawaited(audio?.close());
  }

  @override
  Future<void> dispose() async => disposed = true;
}

class FakeClient extends AgentChatClient {
  FakeClient() : super(client: http.Client(), baseUrl: 'http://fake');

  final List<Uint8List> got = [];
  final List<Completer<String>> replies = [];

  @override
  Future<String> transcribe(Uint8List wav) {
    got.add(wav);
    final reply = Completer<String>();
    replies.add(reply);
    return reply.future;
  }
}

void main() {
  late FakeRecorder recorder;
  late FakeClient client;
  late ProviderContainer container;
  late List<String> sent;

  setUp(() {
    recorder = FakeRecorder();
    client = FakeClient();
    sent = [];
    container = ProviderContainer(overrides: [
      voiceRecorderProvider.overrideWithValue(recorder),
      agentChatClientProvider.overrideWithValue(client),
      eventsStreamProvider.overrideWith((ref) => const Stream.empty()),
    ]);
    container.read(currentUserIdProvider.notifier).state = 1;
    addTearDown(container.dispose);
  });

  VoiceInputState state() => container.read(voiceInputProvider);

  Future<void> pumpInput(
    WidgetTester tester, {
    Object? conversation = 'a',
    bool enabled = true,
    bool streaming = false,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: BmoTheme.themeData,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AgentInput(
                isStreaming: streaming,
                enabled: enabled,
                conversationKey: conversation,
                onSend: sent.add,
                onCancel: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> talk(WidgetTester tester, {double seconds = 1}) async {
    await tester.tap(find.byTooltip('falar'));
    await tester.pump();
    recorder.speak(seconds: seconds);
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.tap(find.byTooltip('enviar'));
    await tester.pump(kVoiceTail);
    await tester.pump();
  }

  Future<void> answer(WidgetTester tester, Object reply) async {
    reply is String
        ? client.replies.last.complete(reply)
        : client.replies.last.completeError(reply);
    await tester.pump();
    await tester.pump();
  }

  String field(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('fala, envia e o texto vai direto para o chat', (tester) async {
    await pumpInput(tester);
    await talk(tester, seconds: 7);
    expect(find.byType(VoiceInputBar), findsOneWidget);
    expect(find.text('0:07'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await finish(tester);
    expect(find.text('entendendo...'), findsOneWidget);
    expect(client.got.single.length, 44 + 7 * 32000);

    await answer(tester, 'que horas são');
    expect(sent, ['que horas são']);
    expect(field(tester), '');
    expect(find.byTooltip('falar'), findsOneWidget);
    expect(recorder.stops, greaterThan(0));
  });

  testWidgets('o fim da palavra que chega depois do toque é guardado',
      (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await tester.tap(find.byTooltip('enviar'));
    await tester.pump(const Duration(milliseconds: 100));
    recorder.speak(seconds: 0.5);
    await tester.pump(kVoiceTail);
    await tester.pump();
    expect(client.got.single.length, 44 + 48000);
    await answer(tester, 'ok');
  });

  testWidgets('campo com texto mostra enviar; vazio mostra microfone',
      (tester) async {
    await pumpInput(tester);
    expect(find.byTooltip('falar'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'oi');
    await tester.pump();
    expect(find.byTooltip('falar'), findsNothing);
    await tester.tap(find.byTooltip('enviar'));
    await tester.pump();
    expect(sent, ['oi']);
    expect(find.byTooltip('falar'), findsOneWidget);
  });

  testWidgets('BMO respondendo mostra parar; carregando desliga o microfone',
      (tester) async {
    await pumpInput(tester, streaming: true, enabled: false);
    expect(find.byTooltip('parar'), findsOneWidget);
    await pumpInput(tester, enabled: false);
    await tester.tap(find.byTooltip('falar'), warnIfMissed: false);
    await tester.pump();
    expect(recorder.starts, 0);
  });

  testWidgets('cancelar joga o áudio fora e solta o microfone', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await tester.tap(find.byTooltip('cancelar'));
    await tester.pump();
    expect(client.got, isEmpty);
    expect(recorder.stops, 1);
    expect(find.byType(TextField), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('cancelar durante a transcrição ignora a resposta',
      (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await finish(tester);
    await tester.tap(find.byTooltip('cancelar'));
    await tester.pump();
    await answer(tester, 'tarde demais');
    expect(sent, isEmpty);
    expect(field(tester), '');
  });

  testWidgets('Enter envia e Esc cancela', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byType(VoiceInputBar), findsNothing);

    await talk(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(kVoiceTail);
    await tester.pump();
    await answer(tester, 'oi');
    expect(sent, ['oi']);
  });

  testWidgets('trocar de conversa no meio deixa o texto no campo',
      (tester) async {
    await pumpInput(tester, conversation: 'a');
    await talk(tester);
    await finish(tester);
    await pumpInput(tester, conversation: 'b');
    await answer(tester, 'apaga a tarefa');
    expect(sent, isEmpty);
    expect(field(tester), 'apaga a tarefa');
  });

  testWidgets('BMO ocupado quando o texto chega: fica no campo', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await finish(tester);
    await pumpInput(tester, enabled: false);
    await answer(tester, 'bom dia');
    expect(sent, isEmpty);
    expect(field(tester), 'bom dia');
  });

  testWidgets('limite de tempo para sozinho e deixa para conferir',
      (tester) async {
    await pumpInput(tester);
    await talk(tester, seconds: kVoiceMaxSeconds - 1);
    await tester.pump();
    expect(state().phase, VoiceInputPhase.transcribing);
    expect(client.got.single.length, lessThanOrEqualTo(44 + 120 * 32000));
    await answer(tester, 'texto longo');
    expect(sent, isEmpty);
    expect(field(tester), 'texto longo');
  });

  testWidgets('gravação cortada pelo aparelho não envia sozinha',
      (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await recorder.audio!.close();
    await tester.pump();
    await tester.pump();
    await answer(tester, 'eu queria');
    expect(sent, isEmpty);
    expect(field(tester), 'eu queria');
  });

  testWidgets('servidor fora: o áudio fica guardado e dá para tentar de novo',
      (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await finish(tester);
    await answer(tester, http.ClientException('caiu'));
    expect(find.text('Não consegui falar com o servidor.'), findsOneWidget);

    await tester.tap(find.text('tentar de novo'));
    await tester.pump();
    expect(find.text('entendendo...'), findsOneWidget);
    expect(client.got[1], client.got[0]);
    await answer(tester, 'agora foi');
    expect(sent, ['agora foi']);
    expect(find.text('Não consegui falar com o servidor.'), findsNothing);
  });

  testWidgets('sem fala: mostra a mensagem do servidor e não repete o áudio',
      (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await finish(tester);
    await answer(
      tester,
      const AgentChatException(422, 'no_speech', 'Não ouvi nada.'),
    );
    expect(find.text('Não ouvi nada.'), findsOneWidget);
    expect(find.text('tentar de novo'), findsNothing);
    await tester.tap(find.byTooltip('fechar aviso'));
    await tester.pump();
    expect(find.text('Não ouvi nada.'), findsNothing);
  });

  testWidgets('erro desconhecido nunca mostra texto técnico', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    await finish(tester);
    await answer(
      tester,
      const AgentChatException(500, 'internal_error', 'An unexpected error'),
    );
    expect(find.text('Não consegui transcrever o áudio.'), findsOneWidget);
  });

  testWidgets('microfone bloqueado', (tester) async {
    recorder.error = VoiceCaptureError.denied;
    await pumpInput(tester);
    await tester.tap(find.byTooltip('falar'));
    await tester.pump();
    expect(find.textContaining('microfone está bloqueado'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('cancelar enquanto pede permissão não deixa gravando',
      (tester) async {
    recorder.permission = Completer<void>();
    await pumpInput(tester);
    await tester.tap(find.byTooltip('falar'));
    await tester.pump();
    expect(find.text('abrindo o microfone...'), findsOneWidget);
    await tester.tap(find.byTooltip('cancelar'));
    await tester.pump();
    final before = recorder.stops;
    recorder.permission!.complete();
    await tester.pump();
    expect(recorder.stops, before + 1);
    expect(state().phase, VoiceInputPhase.idle);
  });

  testWidgets('microfone que não manda som avisa', (tester) async {
    await pumpInput(tester);
    await tester.tap(find.byTooltip('falar'));
    await tester.pump(kVoiceFirstAudioTimeout);
    await tester.pump();
    expect(find.textContaining('Não chegou som'), findsOneWidget);
    expect(recorder.stops, 1);
  });

  testWidgets('sair da tela descarta a gravação', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    // Como no app: a tela sai e o escopo do Riverpod continua.
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SizedBox()),
    );
    await tester.pump();
    expect(recorder.stops, greaterThan(0));
    expect(client.got, isEmpty);
  });

  testWidgets('trocar de perfil descarta a gravação', (tester) async {
    await pumpInput(tester);
    await talk(tester);
    container.read(currentUserIdProvider.notifier).state = 2;
    await tester.pump();
    expect(find.byType(VoiceInputBar), findsNothing);
    expect(recorder.stops, greaterThan(0));
  });

  testWidgets('cabe na tela estreita sem estourar', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpInput(tester);
    await talk(tester);
    for (var i = 0; i < kVoiceLevels + 10; i++) {
      recorder.speak(seconds: 0.05);
      await tester.pump();
    }
    expect(state().levels.length, kVoiceLevels);
    expect(tester.takeException(), isNull);
  });

  test('cliente manda o WAV e lê o texto com acento', () async {
    late http.Request request;
    final real = AgentChatClient(
      client: MockClient((r) async {
        request = r;
        return http.Response.bytes(
          utf8.encode(jsonEncode({'text': 'que horas são'})),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://s',
    );
    expect(await real.transcribe(Uint8List.fromList([1, 2, 3])), 'que horas são');
    expect(request.url.path, '/api/v1/voice/transcribe');
    expect(request.headers['content-type'], startsWith('audio/wav'));
    expect(request.bodyBytes, [1, 2, 3]);
  });
}
