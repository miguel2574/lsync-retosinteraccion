import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/layout.dart';
import '../../core/theme.dart';
import '../bookings/models.dart';
import 'active_lesson_screen.dart';
import 'drive_source.dart';

/// Pantalla 9: antes de la clase. Dos botones grandes: empezar o avisar de que el alumno no ha venido.
class PreLessonScreen extends ConsumerWidget {
  const PreLessonScreen({super.key, required this.booking});

  final Booking booking;

  Future<void> _noShow(BuildContext context) async {
    final close = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿El alumno no ha venido?'),
        content: const Text('La clase se cerrará sin empezar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar clase'),
          ),
        ],
      ),
    );
    if (close != true || !context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Clase cerrada sin empezar.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = LsTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final landscape = isLandscape(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tu clase')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: landscape ? 0 : 8),
            Text(booking.student, textAlign: TextAlign.center, style: text.headlineMedium),
            const SizedBox(height: 4),
            Text(
              '${formatDay(booking.start)} · ${formatRange(booking.start, booking.end)}',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: landscape ? 4 : 12),
            // GPS del móvil para la clase de verdad; el recorrido de demo para enseñarla.
            Center(
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, icon: Icon(Icons.gps_fixed), label: Text('GPS real')),
                  ButtonSegment(value: false, icon: Icon(Icons.route), label: Text('Demo')),
                ],
                selected: {ref.watch(realGpsProvider)},
                onSelectionChanged: (v) => ref.read(realGpsProvider.notifier).set(v.first),
              ),
            ),
            SizedBox(height: landscape ? 8 : 16),
            // En horizontal (móvil en el soporte del coche) los dos botones van lado a lado.
            Expanded(
              child: Flex(
                direction: landscape ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: Material(
                      color: tokens.ink,
                      borderRadius: BorderRadius.circular(tokens.radius),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(tokens.radius),
                        onTap: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => ActiveLessonScreen(
                              booking: booking,
                              realGps: ref.read(realGpsProvider),
                            ),
                          ),
                        ),
                        child: _FitContent(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow_rounded, size: 72, color: tokens.onInk),
                              const SizedBox(height: 8),
                              Text(
                                'Comenzar clase',
                                style: text.headlineSmall?.copyWith(
                                  color: tokens.onInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'Empieza a grabar el recorrido y la velocidad',
                                  textAlign: TextAlign.center,
                                  style: text.bodyMedium?.copyWith(
                                    color: tokens.onInk.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16, height: 16),
                  Expanded(
                    flex: 2,
                    child: Material(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(tokens.radius),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(tokens.radius),
                        onTap: () => _noShow(context),
                        child: _FitContent(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_off_outlined,
                                size: 48,
                                color: scheme.onErrorContainer,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'El alumno no ha venido',
                                style: text.titleLarge?.copyWith(
                                  color: scheme.onErrorContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Cierra la clase sin empezarla',
                                style: text.bodyMedium?.copyWith(color: scheme.onErrorContainer),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Contenido de los dos botones grandes: centrado y, si no cabe (en horizontal y con texto
/// grande), se encoge entero en vez de cortarse. El texto se reparte en líneas con el ancho
/// del botón antes de encoger.
class _FitContent extends StatelessWidget {
  const _FitContent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: constraints.maxWidth - 16, child: child),
          ),
        ),
      ),
    );
  }
}
