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

/// Filtro das missões pendentes que a Home Pixel lê.
///
/// É o mesmo do card de Missões da dashboard, então os dois
/// compartilham a mesma busca e o mesmo cache.
const TasksFilter kFiltroPendentes = (
  status: 'pending',
  folderId: null,
  parentId: 0,
  includeSubtasks: true,
);

/// Quantas missões cabem na coluna Missões da Home.
const kMissoesNaHome = 4;

/// As missões da Home, na ordem do pedido de 30/12/2026: primeiro as
/// atrasadas (a mais antiga antes), depois as de hoje (com horário antes, na
/// ordem do horário) e, só se sobrar lugar, as sem data. Feitas não entram, e
/// as que só vencem depois de hoje (a próxima vez de uma recorrente, por
/// exemplo) também não.
List<Task> missoesDaHome(
  Iterable<Task> pendentes, {
  required DateTime agora,
  int limite = kMissoesNaHome,
}) {
  final hoje = DateTime(agora.year, agora.month, agora.day);
  DateTime diaDe(DateTime d) => DateTime(d.year, d.month, d.day);

  final atrasadas = <Task>[];
  final deHoje = <Task>[];
  final semData = <Task>[];
  for (final t in pendentes) {
    if (t.status != TaskStatus.pending || t.completedAt != null) continue;
    final due = t.dueDate;
    if (due == null) {
      semData.add(t);
    } else if (diaDe(due).isBefore(hoje)) {
      atrasadas.add(t);
    } else if (diaDe(due) == hoje) {
      deHoje.add(t);
    }
  }

  int porId(Task a, Task b) => a.id.compareTo(b.id);
  atrasadas.sort((a, b) {
    final c = a.dueDate!.compareTo(b.dueDate!);
    return c != 0 ? c : porId(a, b);
  });
  deHoje.sort((a, b) {
    final ha = a.dueTime, hb = b.dueTime;
    if (ha != null && hb != null) {
      final c = ha.compareTo(hb);
      if (c != 0) return c;
    } else if (ha != null) {
      return -1;
    } else if (hb != null) {
      return 1;
    }
    return porId(a, b);
  });
  semData.sort((a, b) {
    final c = a.sortOrder.compareTo(b.sortOrder);
    return c != 0 ? c : porId(a, b);
  });

  return [...atrasadas, ...deHoje, ...semData].take(limite).toList();
}

/// As missões da coluna Missões da Home (ver [missoesDaHome]).
///
/// Vêm do mesmo recorte do card de Missões da dashboard: a pasta padrão mais
/// o que vence hoje ou já venceu.
final missoesDaHomeProvider = Provider<AsyncValue<List<Task>>>((ref) {
  return ref
      .watch(dashboardMissionsProvider)
      .whenData((pendentes) => missoesDaHome(pendentes, agora: DateTime.now()));
});

/// Conclui a missão. A lista de pendentes volta do servidor sem ela, e a
/// missão some da Home.
Future<void> concluirMissao(WidgetRef ref, int taskId) async {
  await ref.read(tasksProvider(kFiltroPendentes).notifier).complete(taskId);
}
