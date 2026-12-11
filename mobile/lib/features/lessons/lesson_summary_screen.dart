import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../core/dates.dart';
import '../../core/format.dart';
import '../../core/layout.dart';
import '../../core/map.dart';
import '../../core/widgets.dart';
import '../bookings/models.dart';
import 'models.dart';

/// Pantalla 11: resumen de la clase con sus cifras y cada falta o comentario.
/// Se abre al terminar una clase y desde el historial.
class LessonSummaryScreen extends StatelessWidget {
  const LessonSummaryScreen({
    super.key,
    required this.booking,
    required this.result,
    this.fromHistory = false,
  });

  final Booking booking;
  final LessonResult result;

  /// Si se abre desde el historial, el botón vuelve a él; si no, al inicio.
  final bool fromHistory;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen de la clase')),
      // En horizontal o en tablet: cifras y mapa a la izquierda, faltas y comentarios a la derecha.
      body: AdaptiveList(
        splitAt: result.track.length > 1 ? 3 : 1,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${booking.student} · ${formatLessonLength(result.duration)}',
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${formatDay(booking.start)} · con ${booking.instructor}',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  // Wrap: con texto grande las cifras bajan de línea en vez de cortarse.
                  Wrap(
                    spacing: 28,
                    runSpacing: 12,
                    children: [
                      StatValue(label: 'Distancia', value: formatKm(result.km), large: true),
                      StatValue(
                        label: 'Velocidad media',
                        value: '${result.averageSpeed.round()} km/h',
                        large: true,
                      ),
                      StatValue(label: 'Bruscos', value: '${result.harshBrakes}', large: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Revisión en el mapa: el recorrido de la clase y dónde se anotó cada cosa.
          if (result.track.length > 1) ...[const SizedBox(height: 12), _RouteMap(result: result)],
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              header: true,
              child: Text(
                'Comentarios y faltas',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${plural(result.faults, 'falta', 'faltas')} · '
              '${plural(result.comments, 'comentario', 'comentarios')}',
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (result.events.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No se anotó nada en esta clase.'),
              ),
            ),
          for (final e in result.events)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EventCard(event: e, clock: booking.start.add(e.at)),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: fromHistory
                ? () => Navigator.pop(context)
                : () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: Text(fromHistory ? 'Volver al historial' : 'Volver al inicio'),
          ),
        ],
      ),
    );
  }
}

/// Una falta o un comentario: tipo (con icono, color y palabra), hora, tema y nota.
class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.clock});

  final LessonEvent event;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isFault = event.kind == EventKind.fault;
    final meta = [formatTime(clock), ?event.topic].join(' · ');

    return Semantics(
      container: true,
      label: '${event.label}, $meta${event.note == null ? '' : '. ${event.note}'}',
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(
                    label: event.label,
                    icon: isFault ? Icons.warning_amber_rounded : Icons.chat_bubble_outline,
                    color: isFault ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      meta,
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              if (event.note != null) ...[
                const SizedBox(height: 10),
                Text(event.note!, style: text.bodyLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Mapa del resumen: el recorrido real y una chapa por falta (roja, con aviso) o comentario
/// (azul, con bocadillo), en el sitio donde se anotó.
class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.result});

  final LessonResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final faults = result.faults;
    final comments = result.comments;
    return Semantics(
      label:
          'Mapa del recorrido de la clase con ${plural(faults, 'falta', 'faltas')} y '
          '${plural(comments, 'comentario', 'comentarios')} marcados donde ocurrieron',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 240,
          child: LsMap(
            key: const Key('summary-map'),
            interactive: false,
            cameraFit: CameraFit.coordinates(
              coordinates: result.track,
              padding: const EdgeInsets.all(28),
            ),
            children: [
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: result.track,
                    color: scheme.primary,
                    strokeWidth: 5,
                    borderColor: Colors.white,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  for (final e in result.events)
                    if (e.where != null)
                      Marker(
                        point: e.where!,
                        width: 30,
                        height: 30,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: e.kind == EventKind.fault ? scheme.error : scheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(
                            e.kind == EventKind.fault
                                ? Icons.warning_amber_rounded
                                : Icons.chat_bubble_outline,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
