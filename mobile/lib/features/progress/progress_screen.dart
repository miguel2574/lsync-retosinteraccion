import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../accessibility/settings_widgets.dart';
import 'models.dart';
import 'zone_map.dart';

/// Pantalla con el resumen, el mapa de zonas, la leyenda y el detalle de la zona elegida.
/// El alumno ve su progreso y el profesor el de su alumno (solo cambia el título).
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, this.studentName});

  /// Nombre del alumno cuyo progreso se muestra; solo lo pasa el profesor.
  final String? studentName;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? selectedId;
  bool showRoutes = true;

  /// Nivel elegido en la leyenda: el mapa resalta solo sus zonas.
  ZoneLevel? filter;

  void _selectZone(Zone zone) {
    setState(() => selectedId = selectedId == zone.id ? null : zone.id);
  }

  @override
  Widget build(BuildContext context) {
    final zones = ref.watch(zonesProvider);
    final routes = ref.watch(routesProvider);
    final visited = zones.where((z) => z.level != ZoneLevel.unvisited).length;
    final counts = {
      for (final level in ZoneLevel.values) level: zones.where((z) => z.level == level).length,
    };
    final selected = zones.where((z) => z.id == selectedId).firstOrNull;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.studentName == null ? 'Mapa de progreso' : 'Progreso de ${widget.studentName}',
        ),
      ),
      // En horizontal o en tablet, la leyenda a la izquierda y el mapa a la derecha.
      body: AdaptiveList(
        splitAt: 3,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Demostración: recorridos GPS simulados de las clases.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Has conducido por $visited de ${zones.length} zonas',
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Toca un nivel para ver solo sus zonas en el mapa.',
                    style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  ZoneLegend(
                    counts: counts,
                    selected: filter,
                    onSelected: (level) => setState(() => filter = level),
                  ),
                  if (filter != null) ...[
                    const SizedBox(height: 12),
                    // La misma información en texto: no hace falta distinguir ningún color.
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        '${filter!.label}: '
                        '${zones.where((z) => z.level == filter).map((z) => z.name).join(', ')}.',
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 420,
              child: ZoneMap(
                zones: zones,
                routes: routes,
                selectedId: selectedId,
                onZoneTap: _selectZone,
                showRoutes: showRoutes,
                highlight: filter,
              ),
            ),
          ),
          SettingsSwitchTile(
            icon: Icons.route_outlined,
            title: 'Mostrar recorridos GPS',
            subtitle: 'Líneas de tus últimas clases',
            value: showRoutes,
            onChanged: (value) => setState(() => showRoutes = value),
          ),
          Semantics(
            liveRegion: true,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: selected == null
                    ? const Text('Toca una zona del mapa para ver el detalle.')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(selected.name, style: text.titleMedium),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(selected.level.icon, size: 18),
                              const SizedBox(width: 6),
                              Text(selected.level.label),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${selected.classes} clases · ${selected.faults} faltas'),
                          const SizedBox(height: 4),
                          Text(selected.level.description, style: text.bodySmall),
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
