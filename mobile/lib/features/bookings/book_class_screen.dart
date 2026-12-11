import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/layout.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../auth/session.dart';
import 'bookings_provider.dart';
import 'day_status.dart';
import 'models.dart';
import 'month_calendar.dart';

/// Pantallas 4 y 4b: calendario de clases futuras y reserva con confirmación.
/// [initialDay] e [initialHour] vienen de una orden por voz ("reservar el jueves a las diez"):
/// la pantalla se abre en ese día y, si la hora está libre, pide confirmar la reserva.
class BookClassScreen extends ConsumerStatefulWidget {
  const BookClassScreen({super.key, this.initialDay, this.initialHour});

  final DateTime? initialDay;
  final int? initialHour;

  @override
  ConsumerState<BookClassScreen> createState() => _BookClassScreenState();
}

class _BookClassScreenState extends ConsumerState<BookClassScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = ref.read(nowProvider);
    _selected = dateOnly(widget.initialDay ?? now.add(const Duration(days: 1)));
    _month = DateTime(_selected.year, _selected.month);
    if (widget.initialDay != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bookFromVoice());
    }
  }

  /// Orden por voz: confirma la hora pedida o explica por qué no se puede.
  void _bookFromVoice() {
    if (!mounted) return;
    final slots = slotsOn(_selected, ref.read(bookingsProvider), ref.read(nowProvider));
    final hour = widget.initialHour;
    final slot = hour == null ? null : slots.where((s) => s.start.hour == hour).firstOrNull;
    if (slot != null) {
      _confirm(slot);
      return;
    }
    final day = formatDay(_selected);
    final message = slots.isEmpty
        ? '$day: no hay horas libres.'
        : hour == null
        ? '$day: elige una hora libre.'
        : 'A las $hour:00 no hay hueco. Elige otra hora libre.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirm(Slot slot) async {
    final book = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Reservar esta clase?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogLine(icon: Icons.event_outlined, text: formatDay(slot.start)),
            _DialogLine(icon: Icons.schedule, text: formatRange(slot.start, slot.end)),
            _DialogLine(icon: Icons.person_outline, text: 'Con ${slot.instructor}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reservar'),
          ),
        ],
      ),
    );
    if (book != true || !mounted) return;
    ref.read(bookingsProvider.notifier).book(slot, ref.read(sessionProvider).user!.name);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Clase reservada: ${formatDay(slot.start)}, ${formatTime(slot.start)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider);
    final all = ref.watch(bookingsProvider);
    final user = ref.watch(sessionProvider).user!;
    final mine = bookingsOf(all, name: user.name, instructor: false);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    DayStatus? statusOf(DateTime day) {
      for (final b in mine) {
        if (sameDay(b.start, day)) {
          return b.status == BookingStatus.done ? DayStatus.done : DayStatus.booked;
        }
      }
      return slotsOn(day, all, now).isEmpty ? null : DayStatus.free;
    }

    final slots = slotsOn(_selected, all, now);
    final dayBookings = mine.where((b) => sameDay(b.start, _selected)).toList();

    final calendarPart = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: ScreenHint(
          icon: Icons.confirmation_number_outlined,
          text:
              'Te quedan ${plural(classesLeft(all, user.name), 'clase', 'clases')} '
              'en tu bono',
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
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: CalendarLegend()),
            ],
          ),
        ),
      ),
    ];
    final dayPart = <Widget>[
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
      for (final b in dayBookings)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconCircle(letter: b.instructor.characters.first),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tu clase: ${formatRange(b.start, b.end)}', style: text.titleMedium),
                        Text('Con ${b.instructor}', style: text.bodyMedium),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: _statusOf(b).label,
                    icon: _statusOf(b).icon,
                    color: _statusOf(b).colorIn(LsTokens.of(context).palette),
                  ),
                ],
              ),
            ),
          ),
        ),
      if (slots.isEmpty && dayBookings.isEmpty)
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 4, 8, 16),
          child: Text('No hay horas libres este día.'),
        ),
      if (slots.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Horas libres',
                    style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      IconCircle(letter: slots.first.instructor.characters.first),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(slots.first.instructor, style: text.titleMedium),
                            Text(
                              'Clases de $lessonMinutes minutos',
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in slots)
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            minimumSize: Size(96, LsTokens.of(context).controlHeight),
                          ),
                          onPressed: () => _confirm(s),
                          child: Text(formatTime(s.start)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Clases futuras')),
      // En tablet o en horizontal, el mes y las horas del día van uno al lado del otro.
      body: windowClassOf(context) == WindowClass.compact
          ? ListView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              children: [...calendarPart, const SizedBox(height: 20), ...dayPart],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    children: calendarPart,
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    children: dayPart,
                  ),
                ),
              ],
            ),
    );
  }
}

DayStatus _statusOf(Booking b) =>
    b.status == BookingStatus.done ? DayStatus.done : DayStatus.booked;

/// Línea del diálogo de reserva: icono y dato.
class _DialogLine extends StatelessWidget {
  const _DialogLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ExcludeSemantics(child: Icon(icon, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
