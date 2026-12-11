import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/dates.dart';
import '../../core/patterns.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'day_status.dart';

/// Calendario de un mes (semana desde el lunes). Cada día con estado se pinta con su color,
/// su trama y su icono; la selección se marca con un borde.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.statusOf,
    required this.onSelect,
    required this.onMonthChanged,
    this.today,
  });

  /// Día 1 del mes que se muestra.
  final DateTime month;
  final DateTime selected;
  final DayStatus? Function(DateTime day) statusOf;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onMonthChanged;

  /// Día de hoy, que se marca con borde y subrayado.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    final rows = ((offset + daysInMonth) / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Mes anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  formatMonth(month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Mes siguiente',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in const ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
              Expanded(
                child: ExcludeSemantics(
                  child: Center(
                    child: Text(
                      d,
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(context, r * 7 + c - offset + 1, daysInMonth)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int dayNumber, int daysInMonth) {
    final cellHeight = math.max(48.0, LsTokens.of(context).controlHeight);
    if (dayNumber < 1 || dayNumber > daysInMonth) return SizedBox(height: cellHeight);
    final day = DateTime(month.year, month.month, dayNumber);
    final status = statusOf(day);
    final isSelected = sameDay(day, selected);
    final isToday = today != null && sameDay(day, today!);
    final scheme = Theme.of(context).colorScheme;
    final tokens = LsTokens.of(context);
    final radius = BorderRadius.circular(10);
    final color = status?.colorIn(tokens.palette);

    final Widget content;
    if (status == null) {
      // Día sin clases: número sobre la tarjeta; hoy, con borde y subrayado.
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest.withValues(alpha: 0.7),
          borderRadius: radius,
          border: isToday ? Border.all(color: scheme.outline, width: 1.5) : null,
        ),
        child: Center(
          child: Text(
            '$dayNumber',
            style: TextStyle(
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              color: scheme.onSurface,
              decoration: isToday ? TextDecoration.underline : null,
            ),
          ),
        ),
      );
    } else {
      // Día con estado: color sólido detrás del número (siempre legible) y, abajo, una franja
      // con la trama y el icono del estado. Así no depende solo del color.
      final fg = foregroundOn(color!);
      content = ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$dayNumber',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: fg,
                        decoration: isToday ? TextDecoration.underline : null,
                        decorationColor: fg,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: cellHeight * 0.36,
                child: PatternBox(
                  color: color,
                  pattern: status.pattern,
                  borderRadius: 0,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      child: Padding(
                        padding: const EdgeInsets.all(1),
                        child: Icon(status.icon, size: 12, color: fg),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${formatDay(day)}${isToday ? ', hoy' : ''}'
          '${status == null ? '' : ', ${status.label}'}',
      excludeSemantics: true,
      child: SizedBox(
        height: cellHeight,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => onSelect(day),
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Container(
                foregroundDecoration: isSelected
                    ? BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(color: scheme.onSurface, width: 3),
                      )
                    : null,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leyenda del calendario: el nombre de cada estado con su icono y, debajo, una muestra con
/// su color y su trama (las mismas que en los días).
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key, this.statuses = DayStatus.values});

  final List<DayStatus> statuses;

  @override
  Widget build(BuildContext context) {
    final palette = LsTokens.of(context).palette;
    return Row(
      children: [
        for (var i = 0; i < statuses.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                StatusChip(
                  label: statuses[i].label,
                  icon: statuses[i].icon,
                  color: statuses[i].colorIn(palette),
                  plain: true,
                ),
                const SizedBox(height: 4),
                PatternBox(
                  color: statuses[i].colorIn(palette),
                  pattern: statuses[i].pattern,
                  borderRadius: 7,
                  size: const Size(double.infinity, 14),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
