import 'package:latlong2/latlong.dart';

import 'demo_streets.dart';

const _distance = Distance();

/// Longitud en km de [points] recorridos en orden.
double routeKm(List<LatLng> points) {
  var meters = 0.0;
  for (var i = 1; i < points.length; i++) {
    meters += _distance.as(LengthUnit.Meter, points[i - 1], points[i]);
  }
  return meters / 1000;
}

/// Recorrido de demo de la clase: una vuelta por calles reales del centro de Albacete
/// (Altozano, Paseo de la Libertad, Abelardo Sánchez), con un punto cada 20 m para que el
/// coche avance con suavidad y siempre por la calle.
final demoRoute = resample(lessonStreets, 20);

/// Longitud de [demoRoute] en km.
final demoRouteKm = routeKm(lessonStreets);

/// Reparte puntos cada [stepMeters] a lo largo de [points], siguiendo sus tramos (sin atajos).
List<LatLng> resample(List<LatLng> points, double stepMeters) {
  if (points.length < 2) return List.of(points);
  final result = <LatLng>[points.first];
  var carried = 0.0; // metros recorridos desde el último punto añadido
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    final length = _distance.as(LengthUnit.Meter, a, b);
    var along = stepMeters - carried;
    while (along <= length) {
      final t = along / length;
      result.add(
        LatLng(
          a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t,
        ),
      );
      along += stepMeters;
    }
    carried = (carried + length) % stepMeters;
  }
  if (result.last != points.last) result.add(points.last);
  return result;
}
