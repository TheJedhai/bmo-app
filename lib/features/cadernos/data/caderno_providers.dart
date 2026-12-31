import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/http/client_factory.dart';
import '../../../core/identity/identity_state.dart';
import 'caderno.dart';
import 'caderno_client.dart';
import 'caderno_repository.dart';

// Providers escritos à mão, como os dos hábitos (sem build_runner).

final cadernoClientProvider = Provider<CadernoClient>((ref) {
  return CadernoClient(client: ref.watch(httpClientProvider), baseUrl: Env.bmoServerUrl);
});

final cadernoRepositoryProvider = Provider<CadernoRepository>((ref) {
  return CadernoRepository(ref.watch(cadernoClientProvider));
});

/// Cadernos do usuário, com a contagem de ideias por estado.
final cadernosProvider = FutureProvider<List<Caderno>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(cadernoRepositoryProvider).cadernos();
});

/// Quantas ideias estão prontas esperando decisão, somando os cadernos.
/// Zero enquanto carrega ou se falhar (é só o contador do lugar).
final ideiasProntasProvider = Provider<int>((ref) {
  final lista = ref.watch(cadernosProvider).valueOrNull ?? const <Caderno>[];
  return lista.fold<int>(0, (s, c) => s + c.prontas);
});

/// Ideias de um caderno (todas; a tela agrupa por estado).
final ideiasDoCadernoProvider = FutureProvider.family<List<IdeiaCaderno>, int>((ref, cadernoId) async {
  return ref.watch(cadernoRepositoryProvider).ideias(cadernoId);
});

/// Ideia inteira, com a ficha e as anotações.
final ideiaCompletaProvider =
    FutureProvider.family<IdeiaCaderno, ({int caderno, int ideia})>((ref, chave) async {
  return ref.watch(cadernoRepositoryProvider).ideia(chave.caderno, chave.ideia);
});

/// As noites do caderno da última semana, da mais nova para a mais velha.
final noitesDoCadernoProvider = FutureProvider<List<NoiteCaderno>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(cadernoRepositoryProvider).noites();
});

/// Decide uma ideia e recarrega o que muda na tela.
Future<IdeiaCaderno> decidirIdeia(
  WidgetRef ref,
  IdeiaCaderno ideia,
  DecisaoIdeia acao, {
  String? motivo,
}) async {
  final nova = await ref.read(cadernoRepositoryProvider).decidir(ideia.cadernoId, ideia.id, acao, motivo: motivo);
  ref.invalidate(cadernosProvider);
  ref.invalidate(ideiasDoCadernoProvider(ideia.cadernoId));
  ref.invalidate(ideiaCompletaProvider((caderno: ideia.cadernoId, ideia: ideia.id)));
  return nova;
}

/// Recarrega tudo do caderno (puxar para atualizar, tentar de novo).
void recarregarCaderno(WidgetRef ref) {
  ref.invalidate(cadernosProvider);
  ref.invalidate(noitesDoCadernoProvider);
  ref.invalidate(ideiasDoCadernoProvider);
  ref.invalidate(ideiaCompletaProvider);
}
