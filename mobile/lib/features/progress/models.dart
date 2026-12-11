import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../demo/demo_progress.dart';

/// Nivel de práctica de una zona del mapa de progreso.
enum ZoneLevel {
  unvisited('Sin visitar', 'Todavía no has conducido por aquí.'),
  low('Poca práctica', 'Has pasado pocas veces: conviene practicar más.'),
  mastered('Dominada', 'La conduces con soltura.'),
  faults('Muchas faltas', 'Cometes muchas faltas aquí: repásala con tu profesor.');

  const ZoneLevel(this.label, this.description);

  final String label;
  final String description;

  /// Nivel según las clases y las faltas; el orden de las reglas importa.
  static ZoneLevel from(int classes, int faults) {
    if (classes == 0) return ZoneLevel.unvisited;
    if (faults / classes >= 1.5) return ZoneLevel.faults;
    if (classes >= 3) return ZoneLevel.mastered;
    return ZoneLevel.low;
  }
}

/// Zona hexagonal de la ciudad con su historial de clases y faltas.
@immutable
class Zone {
  const Zone({
    required this.id,
    required this.name,
    required this.q,
    required this.r,
    required this.classes,
    required this.faults,
  });

  final String id;
  final String name;

  /// Coordenadas axiales del hexágono.
  final int q;
  final int r;

  final int classes;
  final int faults;

  ZoneLevel get level => ZoneLevel.from(classes, faults);
}

/// Puntos GPS, en orden, del recorrido de una clase.
typedef GpsRoute = List<LatLng>;

final zonesProvider = Provider<List<Zone>>((ref) => demoZones);
final routesProvider = Provider<List<GpsRoute>>((ref) => demoRoutes);
