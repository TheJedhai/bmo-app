import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/http/client_factory.dart';
import '../../../core/identity/identity_state.dart';
import 'habito.dart';
import 'habitos_client.dart';
import 'habitos_repository.dart';

// Providers escritos à mão, como os da Home Pixel (sem build_runner).

final habitosClientProvider = Provider<HabitosClient>((ref) {
  return HabitosClient(client: ref.watch(httpClientProvider), baseUrl: Env.bmoServerUrl);
});

final habitosRepositoryProvider = Provider<HabitosRepository>((ref) {
  return HabitosRepository(ref.watch(habitosClientProvider));
});

/// Todos os hábitos com o estado de hoje, na ordem da lista.
class HabitosHojeNotifier extends AsyncNotifier<List<Habito>> {
  @override
  Future<List<Habito>> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const [];
    return ref.watch(habitosRepositoryProvider).hoje();
  }

  HabitosRepository get _repo => ref.read(habitosRepositoryProvider);

  void _troca(Habito h) {
    final atual = state.valueOrNull;
    if (atual == null) return;
    state = AsyncData([for (final x in atual) x.id == h.id ? h : x]);
  }

  Habito? _de(int id) {
    for (final h in state.valueOrNull ?? const <Habito>[]) {
      if (h.id == id) return h;
    }
    return null;
  }

  /// +1. A tela muda na hora; se o servidor falhar, volta como estava.
  Future<Habito> marcar(int id) async {
    final antes = _de(id);
    if (antes != null) _troca(antes.comContagem(antes.count + 1));
    try {
      final novo = await _repo.marcar(id);
      _troca(novo);
      ref.invalidate(semanaHabitosProvider);
      return novo;
    } catch (_) {
      if (antes != null) _troca(antes);
      rethrow;
    }
  }

  Future<Habito> desmarcar(int id) async {
    final antes = _de(id);
    if (antes != null) _troca(antes.comContagem(antes.count - 1));
    try {
      final novo = await _repo.desmarcar(id);
      _troca(novo);
      ref.invalidate(semanaHabitosProvider);
      return novo;
    } catch (_) {
      if (antes != null) _troca(antes);
      rethrow;
    }
  }

  Future<void> pular(int id, {bool pulado = true}) async {
    _troca(await _repo.pular(id, pulado: pulado));
    ref.invalidate(semanaHabitosProvider);
  }

  Future<void> criar(DadosHabito d) async {
    await _repo.criar(d);
    _recarregar();
  }

  Future<void> editar(int id, DadosHabito d) async {
    await _repo.editar(id, d);
    _recarregar();
  }

  Future<void> apagar(int id) async {
    await _repo.apagar(id);
    _recarregar();
  }

  Future<void> reordenar(List<int> ids) async {
    final atual = state.valueOrNull;
    if (atual != null) {
      final porId = {for (final h in atual) h.id: h};
      state = AsyncData([for (final i in ids) if (porId[i] != null) porId[i]!]);
    }
    await _repo.reordenar(ids);
    _recarregar();
  }

  void _recarregar() {
    ref.invalidateSelf();
    ref.invalidate(semanaHabitosProvider);
  }
}

final habitosHojeProvider = AsyncNotifierProvider<HabitosHojeNotifier, List<Habito>>(HabitosHojeNotifier.new);

/// Os últimos 7 dias, do mais antigo até hoje.
final semanaHabitosProvider = FutureProvider<List<DiaHabitos>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(habitosRepositoryProvider).semana();
});
