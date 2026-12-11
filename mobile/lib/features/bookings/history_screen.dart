import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../auth/session.dart';
import '../lessons/lesson_summary_screen.dart';
import 'bookings_provider.dart';
import 'day_status.dart';
import 'models.dart';

/// Pantalla 5: historial de clases ya realizadas. Cada una abre su resumen con las faltas y
/// los comentarios.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user!;
    final done = bookingsOf(
      ref.watch(bookingsProvider),
      name: user.name,
      instructor: user.isInstructor,
    ).where((b) => b.status == BookingStatus.done).toList().reversed.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Historial de clases')),
      body: done.isEmpty
          ? const Center(child: Text('Todavía no hay clases realizadas.'))
          // En horizontal o en tablet, las clases van de dos en dos.
          : AdaptiveList(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                for (final b in done)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _HistoryCard(
                      booking: b,
                      withWhom: user.isInstructor ? b.student : b.instructor,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.booking, required this.withWhom});

  final Booking booking;
  final String withWhom;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = LsTokens.of(context);
    final b = booking;
    final faults = plural(b.faults, 'falta', 'faltas');
    final comments = plural(b.comments, 'comentario', 'comentarios');

    return Semantics(
      button: true,
      label:
          '${formatDay(b.start)}, ${formatRange(b.start, b.end)}, con $withWhom. '
          '${DayStatus.done.label}. ${formatKm(b.km)}, $faults, $comments',
      hint: 'Ver el resumen de la clase',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  LessonSummaryScreen(booking: b, result: lessonResultOf(b), fromHistory: true),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatDay(b.start),
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusChip(
                      label: DayStatus.done.label,
                      icon: Icons.check_circle_outline,
                      color: tokens.palette.done,
                      plain: true,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatRange(b.start, b.end)} · con $withWhom',
                  style: text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    MetaItem(icon: Icons.route_outlined, text: formatKm(b.km)),
                    MetaItem(icon: Icons.warning_amber_rounded, text: faults),
                    MetaItem(icon: Icons.chat_bubble_outline, text: comments),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
