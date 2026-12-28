/// Hábito com o estado do dia, como vem de `GET /api/v1/habits/today`.
///
/// `days` usa o número ISO (1 = segunda ... 7 = domingo), igual ao
/// `DateTime.weekday` do Dart; nulo = todo dia.
enum PeriodoHabito { manha, tarde, noite, qualquer }

const kNomesPeriodo = {
  PeriodoHabito.manha: 'Manhã',
  PeriodoHabito.tarde: 'Tarde',
  PeriodoHabito.noite: 'Noite',
  PeriodoHabito.qualquer: 'Qualquer hora',
};

PeriodoHabito periodoDe(String? v) => switch (v) {
      'manha' => PeriodoHabito.manha,
      'tarde' => PeriodoHabito.tarde,
      'noite' => PeriodoHabito.noite,
      _ => PeriodoHabito.qualquer,
    };

/// Como a flor do hábito está hoje.
enum EstadoFlor { broto, meio, aberta }

final class Habito {
  const Habito({
    required this.id,
    required this.title,
    required this.timesPerDay,
    required this.days,
    required this.period,
    required this.reminderTimes,
    required this.sortOrder,
    required this.scheduled,
    required this.count,
    required this.skipped,
    required this.done,
    required this.streak,
    required this.bestStreak,
  });

  final int id;
  final String title;
  final int timesPerDay;
  final List<int>? days;
  final PeriodoHabito period;
  final List<String>? reminderTimes;
  final int sortOrder;

  /// Vale hoje (dia da semana do hábito).
  final bool scheduled;
  final int count;
  final bool skipped;
  final bool done;
  final int streak;
  final int bestStreak;

  int get falta => (timesPerDay - count).clamp(0, timesPerDay).toInt();

  EstadoFlor get flor {
    if (done) return EstadoFlor.aberta;
    if (count > 0) return EstadoFlor.meio;
    return EstadoFlor.broto;
  }

  /// 0 a 1: quanto do dia já foi feito.
  double get progresso => timesPerDay <= 0 ? 0 : (count / timesPerDay).clamp(0.0, 1.0).toDouble();

  factory Habito.fromJson(Map<String, dynamic> j) => Habito(
        id: j['id'] as int,
        title: j['title'] as String,
        timesPerDay: (j['times_per_day'] as num?)?.toInt() ?? 1,
        days: (j['days'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList(),
        period: periodoDe(j['period'] as String?),
        reminderTimes: (j['reminder_times'] as List<dynamic>?)?.map((e) => e as String).toList(),
        sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
        scheduled: j['scheduled'] as bool? ?? true,
        count: (j['count'] as num?)?.toInt() ?? 0,
        skipped: j['skipped'] as bool? ?? false,
        done: j['done'] as bool? ?? false,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        bestStreak: (j['best_streak'] as num?)?.toInt() ?? 0,
      );

  /// Cópia com outra contagem (para o toque aparecer na hora, antes do servidor).
  Habito comContagem(int novo, {bool? pulado}) {
    final c = novo.clamp(0, timesPerDay).toInt();
    return Habito(
      id: id,
      title: title,
      timesPerDay: timesPerDay,
      days: days,
      period: period,
      reminderTimes: reminderTimes,
      sortOrder: sortOrder,
      scheduled: scheduled,
      count: c,
      skipped: pulado ?? (c > 0 ? false : skipped),
      done: c >= timesPerDay,
      streak: streak,
      bestStreak: bestStreak,
    );
  }
}

/// Um dia da faixa da semana (`GET /api/v1/habits/week`).
final class DiaHabitos {
  const DiaHabitos({required this.dia, required this.valiam, required this.feitos, required this.progresso});

  final DateTime dia;
  final int valiam;
  final int feitos;
  final double progresso;

  factory DiaHabitos.fromJson(Map<String, dynamic> j) => DiaHabitos(
        dia: DateTime.parse(j['day'] as String),
        valiam: (j['scheduled'] as num).toInt(),
        feitos: (j['done'] as num).toInt(),
        progresso: (j['progress'] as num).toDouble(),
      );
}

/// O que vai para o servidor ao criar ou editar.
final class DadosHabito {
  const DadosHabito({
    required this.title,
    this.timesPerDay = 1,
    this.days,
    this.period = PeriodoHabito.qualquer,
    this.reminderTimes = const [],
  });

  final String title;
  final int timesPerDay;

  /// ISO 1..7; nulo = todo dia.
  final List<int>? days;
  final PeriodoHabito period;
  final List<String> reminderTimes;

  Map<String, dynamic> toJson() => {
        'title': title,
        'times_per_day': timesPerDay,
        'days': days,
        'period': period.name,
        'reminder_times': reminderTimes.isEmpty ? null : reminderTimes,
      };
}
