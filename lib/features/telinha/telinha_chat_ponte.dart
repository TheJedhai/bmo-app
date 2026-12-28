import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mensagem escrita no campo "Escreva" da Home, esperando o Chat abrir.
///
/// A Home guarda o texto aqui e vai para `/chat`; o Chat manda a mensagem
/// assim que a conversa do dia estiver aberta e limpa este valor.
final mensagemDaHomeProvider = StateProvider<String?>((ref) => null);
