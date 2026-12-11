import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../auth/session.dart';
import 'bookings_provider.dart';
import 'day_status.dart';
import 'models.dart';
import 'month_calendar.dart';

/// Calendario del profesor: sus clases reservadas y realizadas, y el detalle de cada día.
class InstructorAgendaScreen extends ConsumerStatefulWidget {
  const InstructorAgendaScreen({super.key});

  @override
  ConsumerState<InstructorAgendaScreen> createState() => _InstructorAgendaScreenState();
}

class _InstructorAgendaScreenState extends ConsumerState<InstructorAgendaScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = dateOnly(ref.read(nowProvider));
    _month = DateTime(_selected.year, _selected.month);
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider);
    final user = ref.watch(sessionProvider).user!;
    final mine = bookingsOf(ref.watch(bookingsProvider), name: user.name, instructor: true);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final palette = LsTokens.of(context).palette;

    DayStatus? statusOf(DateTime day) {
      for (final b in mine) {
        if (sameDay(b.start, day)) {
          return b.status == BookingStatus.done ? DayStatus.done : DayStatus.booked;
        }
      }
      return null;
    }

    final dayClasses = mine.where((b) => sameDay(b.start, _selected)).toList();
    final thisMonth = mine
        .where((b) => b.status == BookingStatus.booked && b.start.month == _month.month)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis próximas clases')),
      // En horizontal o en tablet, el mes a la izquierda y las clases del día a la derecha.
      body: AdaptiveList(
        splitAt: 2,
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: ScreenHint(
              icon: Icons.calendar_month_outlined,
              text:
                  'Tienes ${plural(thisMonth, 'clase reservada', 'clases reservadas')} '
                  'en ${formatMonth(_month).split(' ').first.toLowerCase()}',
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MonthCalendar(
                    month: _month,
                    selected: _selected,
                    today: dateOnly(now),
                    statusOf: statusOf,
                    onSelect: (d) => setState(() => _selected = d),
                    onMonthChanged: (m) => setState(() => _month = m),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: CalendarLegend(statuses: [DayStatus.booked, DayStatus.done]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Semantics(
              header: true,
              child: Text(
                formatDay(_selected),
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (dayClasses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('No tienes clases este día.'),
            ),
          for (final b in dayClasses)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      IconCircle(letter: b.student.characters.first),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.student, style: text.titleMedium),
                            Text(
                              b.status == BookingStatus.done
                                  ? 'Realizada · ${formatKm(b.km)}'
                                  : 'Clase de $lessonMinutes minutos',
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      // Flexible: con texto muy grande la hora baja de línea en vez de salirse.
                      Flexible(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: (b.status == BookingStatus.done ? palette.done : scheme.primary)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Text(
                              formatRange(b.start, b.end),
                              style: text.titleSmall?.copyWith(
                                color: inkOf(
                                  b.status == BookingStatus.done ? palette.done : scheme.primary,
                                ),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
