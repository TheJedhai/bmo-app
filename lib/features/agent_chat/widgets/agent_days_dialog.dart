import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bmo_app/features/routines/providers/routines_providers.dart';

import '../../../core/theme/bmo_theme.dart';
import '../../../core/widgets/bmo_frame.dart';
import '../data/agent_session.dart';
import '../providers/agent_chat_providers.dart';

const _kMonthNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

const _kWeekdayNames = [
  'Segunda',
  'Terça',
  'Quarta',
  'Quinta',
  'Sexta',
  'Sábado',
  'Domingo',
];

/// Data de "hoje" respeitando a virada do dia (`day_roll`, padrão 04:00):
/// antes da hora da virada, hoje ainda é a data anterior.
DateTime currentDailyDate(DateTime now, String dayRoll) {
  final pieces = dayRoll.split(':');
  final hour = int.tryParse(pieces.first) ?? 4;
  final minute = pieces.length > 1 ? int.tryParse(pieces[1]) ?? 0 : 0;
  final roll = DateTime(now.year, now.month, now.day, hour, minute);
  if (now.isBefore(roll)) {
    return DateTime(now.year, now.month, now.day - 1);
  }
  return DateTime(now.year, now.month, now.day);
}

bool isSameDailyDate(DateTime? day, DateTime date) =>
    day != null &&
    day.year == date.year &&
    day.month == date.month &&
    day.day == date.day;

String _normalize(String value) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = value.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final index = from.indexOf(char);
    buffer.write(index >= 0 ? to[index] : char);
  }
  return buffer.toString();
}

String _monthLabel(DateTime day) =>
    '${_kMonthNames[day.month - 1]} de ${day.year}';

String _dayLabel(DateTime day, DateTime today) {
  if (isSameDailyDate(day, today)) return 'Hoje';
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (isSameDailyDate(day, yesterday)) return 'Ontem';
  return '${_kWeekdayNames[day.weekday - 1]}, ${day.day}';
}

List<String> _searchTokens(AgentSession session, DateTime today) {
  final day = session.day;
  if (day == null) return [_normalize(session.title)];
  final dayText = day.day.toString();
  final paddedDay = dayText.padLeft(2, '0');
  final month = day.month.toString().padLeft(2, '0');
  final monthName = _kMonthNames[day.month - 1];
  final weekday = _kWeekdayNames[day.weekday - 1];
  return [
    _normalize(dayText),
    _normalize(paddedDay),
    _normalize('$dayText/${day.month}'),
    _normalize('$paddedDay/$month'),
    _normalize(monthName),
    _normalize(weekday),
    _normalize('$weekday-feira'),
    _normalize(_dayLabel(day, today)),
  ];
}

bool _matchesQuery(AgentSession session, String query, DateTime today) {
  final normalized = _normalize(query.trim());
  if (normalized.isEmpty) return true;
  final words = normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final tokens = _searchTokens(session, today);
  // Número casa exato ("1" não traz 10 a 19); mês, dia da semana, Hoje e
  // Ontem casam pelo começo da palavra ("nov" acha Novembro).
  bool match(String word) => RegExp(r'\d').hasMatch(word)
      ? tokens.any((token) => token == word)
      : tokens.any((token) => token.startsWith(word));
  return words.every(match);
}

/// Janela "Conversas dos dias": todos os dias em lista preguiçosa, agrupados
/// por mês, com busca. Devolve a sessão escolhida via `Navigator.pop`.
class AgentDaysDialog extends ConsumerStatefulWidget {
  final String? selectedId;

  const AgentDaysDialog({super.key, this.selectedId});

  @override
  ConsumerState<AgentDaysDialog> createState() => _AgentDaysDialogState();
}

class _AgentDaysDialogState extends ConsumerState<AgentDaysDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _close([AgentSession? session]) => Navigator.of(context).pop(session);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < kMobileBreakpoint;
    final theme = Theme.of(context);
    final dailyAsync = ref.watch(dailyAgentSessionsProvider);
    final dayRoll =
        ref.watch(routineConfigProvider).valueOrNull?.dayRoll ?? '04:00';
    final today = currentDailyDate(DateTime.now(), dayRoll);

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Conversas dos dias',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: _close,
                icon: const Icon(Icons.close, color: BmoColors.textSecondary),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            style: theme.textTheme.bodySmall?.copyWith(
              color: BmoColors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'buscar dia, mês ou semana',
              hintStyle: theme.textTheme.bodySmall?.copyWith(
                color: BmoColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 16,
                color: BmoColors.textMuted,
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(
                        Icons.clear,
                        size: 16,
                        color: BmoColors.textMuted,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: BmoColors.screenBgElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: dailyAsync.when(
            loading: () => const _DaysState(
              child: CircularProgressIndicator(color: BmoColors.accentGreen),
            ),
            error: (error, _) => _DaysState(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'não consegui carregar os dias',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: BmoColors.accentRed,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(dailyAgentSessionsProvider),
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            ),
            data: (sessions) => _buildList(sessions, today),
          ),
        ),
      ],
    );

    final shortcut = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _close,
      },
      child: Focus(autofocus: true, child: content),
    );

    if (isMobile) {
      return Dialog.fullscreen(
        backgroundColor: BmoColors.screenBg,
        child: shortcut,
      );
    }
    return Dialog(
      backgroundColor: BmoColors.screenBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: size.height * 0.8,
        ),
        child: shortcut,
      ),
    );
  }

  Widget _buildList(List<AgentSession> sessions, DateTime today) {
    if (sessions.isEmpty) {
      return _buildEmpty('nenhum dia ainda');
    }
    final sorted = [...sessions]..sort((a, b) {
      final left = a.day ?? DateTime(0);
      final right = b.day ?? DateTime(0);
      return right.compareTo(left);
    });
    final filtered = sorted
        .where((session) => session.day != null)
        .where((session) => _matchesQuery(session, _query, today))
        .toList();
    if (filtered.isEmpty) {
      return _buildEmpty('nenhum dia encontrado');
    }

    final rows = <Object>[];
    String? lastMonth;
    for (final session in filtered) {
      final month = _monthLabel(session.day!);
      if (month != lastMonth) {
        rows.add(month);
        lastMonth = month;
      }
      rows.add(session);
    }

    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is String) return _MonthHeader(row);
        final session = row as AgentSession;
        final day = session.day!;
        return _DayRow(
          label: _dayLabel(day, today),
          selected: session.id == widget.selectedId,
          unread: session.unread && isSameDailyDate(day, today),
          onTap: () => _close(session),
        );
      },
    );
  }

  Widget _buildEmpty(String text) {
    return _DaysState(
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: BmoColors.textMuted),
      ),
    );
  }
}

class _DaysState extends StatelessWidget {
  final Widget child;

  const _DaysState({required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final String label;

  const _MonthHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: BmoColors.accentYellow,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final String label;
  final bool selected;
  final bool unread;
  final VoidCallback onTap;

  const _DayRow({
    required this.label,
    required this.selected,
    required this.unread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? BmoColors.screenBgElevated : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: selected
                      ? BmoColors.accentGreen
                      : BmoColors.textPrimary,
                ),
              ),
            ),
            if (unread)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.circle,
                  size: 7,
                  color: BmoColors.accentGreen,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
