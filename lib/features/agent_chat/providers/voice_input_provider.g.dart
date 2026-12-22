// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_input_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$voiceRecorderHash() => r'fd4a007d932eec6916bc15a8fe8f1e48b1e2f166';

/// See also [voiceRecorder].
@ProviderFor(voiceRecorder)
final voiceRecorderProvider = AutoDisposeProvider<VoiceRecorder>.internal(
  voiceRecorder,
  name: r'voiceRecorderProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$voiceRecorderHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef VoiceRecorderRef = AutoDisposeProviderRef<VoiceRecorder>;
String _$voiceInputHash() => r'34a6517f8aef94fe53f08f510c36b431684655db';

/// Fala no chat: grava, manda transcrever e entrega o texto.
///
/// Trocar de perfil ou sair da tela descarta a gravação e solta o microfone.
///
/// Copied from [VoiceInput].
@ProviderFor(VoiceInput)
final voiceInputProvider =
    AutoDisposeNotifierProvider<VoiceInput, VoiceInputState>.internal(
      VoiceInput.new,
      name: r'voiceInputProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$voiceInputHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$VoiceInput = AutoDisposeNotifier<VoiceInputState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
