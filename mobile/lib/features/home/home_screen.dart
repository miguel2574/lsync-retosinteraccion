import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/speaker.dart';
import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/layout.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../accessibility/accessibility_screen.dart';
import '../accessibility/accessibility_settings.dart';
import '../auth/session.dart';
import '../bookings/book_class_screen.dart';
import '../bookings/bookings_provider.dart';
import '../bookings/history_screen.dart';
import '../bookings/instructor_agenda_screen.dart';
import '../bookings/models.dart';
import '../lessons/pre_lesson_screen.dart';
import '../notifications/notices_screen.dart';
import '../progress/progress_screen.dart';
import '../voice/voice_commands.dart';
import '../voice/voice_sheet.dart';

/// Pantallas 3 y 8: inicio del alumno y del profesor, con tarjetas grandes y barra inferior.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  /// Botón Hablar: escucha una orden y la ejecuta. Lo que tiene consecuencias (reservar,
  /// empezar la clase) acaba en la pantalla de siempre, con su confirmación.
  Future<void> _voice(BuildContext context, WidgetRef ref, Booking? next) async {
    final instructor = ref.read(sessionProvider).user!.isInstructor;
    final command = await showVoiceSheet(
      context,
      examples: instructor
          ? const ['Iniciar clase', 'Abre mi agenda', 'Progreso de alumnos']
          : const ['Reservar el jueves a las diez', 'Abre el historial', 'Mapa de progreso'],
    );
    if (command == null || !context.mounted) return;
    void say(String text) {
      if (ref.read(accessibilityProvider).spokenReplies) {
        ref.read(speakerProvider).speak(text);
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }

    switch (command) {
      case BookCommand(:final day, :final hour) when !instructor:
        _open(context, BookClassScreen(initialDay: day, initialHour: hour));
      case OpenCommand(target: VoiceTarget.book) when !instructor:
        _open(context, const BookClassScreen());
      case OpenCommand(target: VoiceTarget.history):
        _open(context, const HistoryScreen());
      case OpenCommand(target: VoiceTarget.progress):
        _open(
          context,
          instructor ? ProgressScreen(studentName: demoStudent.name) : const ProgressScreen(),
        );
      case OpenCommand(target: VoiceTarget.notices):
        _open(context, const NoticesScreen());
      case OpenCommand(target: VoiceTarget.settings):
        _open(context, const AccessibilityScreen());
      case OpenCommand(target: VoiceTarget.agenda || VoiceTarget.book) when instructor:
        _open(context, const InstructorAgendaScreen());
      case OpenCommand(target: VoiceTarget.startLesson) when instructor:
        if (next == null) {
          say('No tienes clases próximas.');
        } else {
          _open(context, PreLessonScreen(booking: next));
        }
      case AnnotateCommand() || FinishLessonCommand() || CountFaultsCommand():
        say(instructor ? 'Eso se hace durante la clase.' : 'Eso solo lo puede hacer tu profesor.');
      default:
        say(instructor ? 'Los alumnos son los que reservan clases.' : 'Eso lo hace tu profesor.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user!;
    final now = ref.watch(nowProvider);
    final all = ref.watch(bookingsProvider);
    final mine = bookingsOf(all, name: user.name, instructor: user.isInstructor);
    final next = mine
        .where((b) => b.status == BookingStatus.booked && b.end.isAfter(now))
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final tokens = LsTokens.of(context);
    final landscape = isLandscape(context);
    // Tablet en horizontal: las baldosas se reparten todo el alto en vez de quedarse arriba.
    final fillActions = landscape && MediaQuery.sizeOf(context).height >= 600;
    final unread = (user.isInstructor ? demoInstructorNotices : demoNotices)
        .where((n) => n.unread)
        .length;

    final intro = <Widget>[
      Text(demoSchoolName, style: text.bodyMedium?.copyWith(color: muted)),
      const SizedBox(height: 2),
      Semantics(header: true, child: Text('Hola, ${user.name}', style: text.headlineMedium)),
      const SizedBox(height: 4),
      Text(
        user.isInstructor ? 'Profesor' : 'Alumno',
        style: text.bodyMedium?.copyWith(color: muted),
      ),
      if (!user.isInstructor) ...[
        const SizedBox(height: 6),
        ScreenHint(
          icon: Icons.confirmation_number_outlined,
          text:
              'Te quedan ${plural(classesLeft(all, user.name), 'clase', 'clases')} '
              'en tu bono',
        ),
      ],
      const SizedBox(height: 20),
      if (user.isInstructor && next != null && sameDay(next.start, now)) ...[
        InfoBanner(
          icon: Icons.notifications_active_outlined,
          tone: BannerTone.warning,
          title: 'Tu clase con ${next.student} es a las ${formatTime(next.start)}',
          subtitle: 'Toca para empezarla',
          onTap: () => _open(context, PreLessonScreen(booking: next)),
        ),
        const SizedBox(height: 12),
      ],
      _NextClassCard(next: next, now: now, instructor: user.isInstructor),
    ];
    final actions = user.isInstructor
        ? ActionGrid(
            columns: 2,
            fill: fillActions,
            children: [
              ActionTile(
                large: fillActions,
                icon: Icons.play_arrow_rounded,
                label: 'Iniciar clase',
                description: 'GPS, velocidad y comentarios por voz',
                primary: true,
                onPressed: () {
                  if (next == null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('No tienes clases próximas.')));
                  } else {
                    _open(context, PreLessonScreen(booking: next));
                  }
                },
              ),
              ActionTile(
                large: fillActions,
                icon: Icons.calendar_month_outlined,
                label: 'Mis próximas clases',
                description: plural(
                  mine.where((b) => b.status == BookingStatus.booked).length,
                  'clase reservada',
                  'clases reservadas',
                ),
                onPressed: () => _open(context, const InstructorAgendaScreen()),
              ),
              ActionTile(
                large: fillActions,
                icon: Icons.route_outlined,
                label: 'Historial',
                description: 'Rutas y comentarios de clases pasadas',
                onPressed: () => _open(context, const HistoryScreen()),
              ),
              ActionTile(
                large: fillActions,
                icon: Icons.map_outlined,
                label: 'Progreso de alumnos',
                description: 'Zonas que dominan y temas a mejorar',
                onPressed: () => _open(context, ProgressScreen(studentName: demoStudent.name)),
              ),
            ],
          )
        : // En horizontal, las tres baldosas en una fila en vez de una debajo de otra.
          ActionGrid(
            columns: 1,
            fill: fillActions,
            children: [
              ActionTile(
                large: fillActions,
                icon: Icons.add,
                label: 'Clases futuras',
                description: 'Reserva o cancela clases prácticas',
                primary: true,
                wide: true,
                onPressed: () => _open(context, const BookClassScreen()),
              ),
              ActionTile(
                large: fillActions,
                icon: Icons.route_outlined,
                label: 'Historial de clases anteriores',
                description: 'Aquí puedes revisar tus rutas y tus comentarios',
                wide: true,
                onPressed: () => _open(context, const HistoryScreen()),
              ),
              ActionTile(
                large: fillActions,
                icon: Icons.map_outlined,
                label: 'Mapa de progreso',
                description: 'Zonas por las que más y menos has circulado',
                wide: true,
                onPressed: () => _open(context, const ProgressScreen()),
              ),
            ],
          );
    final bottomBar = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: tokens.card,
        shape: StadiumBorder(side: BorderSide(color: tokens.glassBorder)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Avisos',
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () => _open(context, const NoticesScreen()),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.ink,
                      foregroundColor: tokens.onInk,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.mic_none),
                    label: const Text('Hablar'),
                    onPressed: () => _voice(context, ref, next),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Ajustes y accesibilidad',
                icon: const Icon(Icons.tune),
                onPressed: () => _open(context, const AccessibilityScreen()),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: landscape
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // A la izquierda el saludo, la próxima clase y la barra (Avisos, Hablar,
                  // Ajustes); a la derecha las acciones, con toda la altura de la pantalla.
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(24, 16, 8, 12),
                            children: intro,
                          ),
                        ),
                        Padding(padding: const EdgeInsets.only(left: 8), child: bottomBar),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: fillActions
                        ? Padding(padding: const EdgeInsets.fromLTRB(8, 16, 24, 16), child: actions)
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(8, 16, 24, 16),
                            children: [actions],
                          ),
                  ),
                ],
              )
            // En vertical, una columna; en tablet no se estira de lado a lado.
            : ReadableWidth(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                        children: [...intro, const SizedBox(height: 12), actions],
                      ),
                    ),
                    bottomBar,
                  ],
                ),
              ),
      ),
    );
  }
}

/// Tarjeta "Próxima clase" con la fecha en grande y cuánto falta.
class _NextClassCard extends StatelessWidget {
  const _NextClassCard({required this.next, required this.now, required this.instructor});

  final Booking? next;
  final DateTime now;
  final bool instructor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final next = this.next;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Próxima clase',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (next != null)
                  StatusChip(label: relativeDay(next.start, now), color: scheme.primary),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              next == null
                  ? 'Sin clases reservadas'
                  : '${formatDay(next.start)} · ${formatTime(next.start)}',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (next != null) ...[
              const SizedBox(height: 2),
              Text(
                'con ${instructor ? next.student : next.instructor}',
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
