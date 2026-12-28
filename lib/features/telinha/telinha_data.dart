import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../habits/data/habito.dart';
import '../habits/data/habitos_providers.dart';
import '../missions/data/missions_providers.dart';
import '../missions/data/models/task.dart';

/// O jardim do dia (pedido de 28/12/2026): as flores respondem aos hábitos,
/// não às missões. Cada hábito que vale hoje é uma flor; as 4 primeiras da
/// lista ficam nos canteiros. Broto = nada feito, meio aberta = começado,
/// aberta = meta do dia cumprida. Pulado fica em broto. Nada murcha.
class JardimDoDia {
  const JardimDoDia({required this.habitos, required this.progresso});

  /// Hábitos que valem hoje, na ordem da lista.
  final List<Habito> habitos;

  /// 0 a 1: parte do dia feita, contando todos os hábitos que valem hoje
  /// (pulados ficam de fora).
  final double progresso;

  static const vazio = JardimDoDia(habitos: [], progresso: 0);

  /// Os hábitos que viram flor (até 4).
  List<Habito> get comFlor => habitos.take(4).toList();

  List<bool> get feitas => [for (final h in comFlor) h.done];
  List<bool> get meias => [for (final h in comFlor) h.flor == EstadoFlor.meio];

  /// De 0 a 4, para o sorriso do chão.
  double get abertas => progresso * 4;

  int get faltam => habitos.where((h) => !h.done && !h.skipped).length;
}

final jardimProvider = Provider<AsyncValue<JardimDoDia>>((ref) {
  final async = ref.watch(habitosHojeProvider);
  return async.whenData((todos) {
    final hoje = todos.where((h) => h.scheduled).toList();
    final contam = hoje.where((h) => !h.skipped).toList();
    final soma = contam.fold<double>(0, (s, h) => s + h.progresso);
    return JardimDoDia(habitos: hoje, progresso: contam.isEmpty ? 0 : soma / contam.length);
  });
});

/// Missões que vencem hoje (ou já venceram), para o botão e a coluna de
/// Missões da Home. Não mexem mais nas flores.
final missoesDeHojeProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final pendentes = ref.watch(dashboardMissionsProvider);
  return pendentes.whenData((l) => l.where(_venceAteHoje).toList());
});

/// Filtros das missões que a Home Pixel lê.
///
/// O pendente é o mesmo do card de Missões da dashboard, então os dois
/// compartilham a mesma busca e o mesmo cache.
const TasksFilter kFiltroPendentes = (
  status: 'pending',
  folderId: null,
  parentId: 0,
  includeSubtasks: true,
);

const TasksFilter kFiltroFeitas = (
  status: 'done',
  folderId: null,
  parentId: 0,
  includeSubtasks: false,
);

/// Um canteiro do jardim: a missão de hoje e se já foi feita.
class Canteiro {
  const Canteiro({required this.task, required this.feita});
  final Task task;
  final bool feita;
}

bool _ehHoje(DateTime d) {
  final agora = DateTime.now();
  final l = d.toLocal();
  return l.year == agora.year && l.month == agora.month && l.day == agora.day;
}

bool _venceAteHoje(Task t) {
  if (t.dueDate == null) return true;
  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final dia = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
  return !dia.isAfter(hoje);
}

/// Até 4 canteiros: as missões de hoje, feitas ou não.
///
/// Pendentes vêm do mesmo recorte do card de Missões (pasta padrão + o que
/// vence hoje ou já venceu), sem as que só vencem depois de hoje (a próxima
/// ocorrência de uma recorrente, por exemplo). Feitas são as concluídas hoje.
/// Ordem por id, para cada missão ficar sempre no mesmo canteiro quando muda
/// de pendente para feita.
final canteirosProvider = Provider<AsyncValue<List<Canteiro>>>((ref) {
  final pendentesAsync = ref.watch(dashboardMissionsProvider);
  final feitasAsync = ref.watch(tasksProvider(kFiltroFeitas));

  if (pendentesAsync is AsyncLoading) return const AsyncLoading();
  if (pendentesAsync.hasError) {
    return AsyncError(pendentesAsync.error!, pendentesAsync.stackTrace!);
  }

  final pendentes = (pendentesAsync.value ?? const <Task>[])
      .where(_venceAteHoje)
      .map((t) => Canteiro(task: t, feita: false));
  // As feitas são um extra: se falharem, o jardim mostra só as pendentes.
  final feitas = (feitasAsync.valueOrNull ?? const <Task>[])
      .where((t) => t.completedAt != null && _ehHoje(t.completedAt!))
      .map((t) => Canteiro(task: t, feita: true));

  final todos = [...feitas, ...pendentes]
    ..sort((a, b) => a.task.id.compareTo(b.task.id));
  return AsyncData(todos.take(4).toList());
});

/// Conclui a missão e atualiza as duas listas.
Future<void> concluirMissao(WidgetRef ref, int taskId) async {
  await ref.read(tasksProvider(kFiltroPendentes).notifier).complete(taskId);
  ref.invalidate(tasksProvider(kFiltroFeitas));
  // Espera a lista de feitas voltar, para a flor não sumir e reaparecer
  // em outro canteiro no meio do caminho.
  try {
    await ref.read(tasksProvider(kFiltroFeitas).future);
  } catch (_) {
    // Sem a lista de feitas o jardim mostra só as pendentes; não é erro.
  }
}
