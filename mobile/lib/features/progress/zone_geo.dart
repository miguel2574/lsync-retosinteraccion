import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/map.dart';
import 'models.dart';

/// Radio de cada hexágono de zona, del centro a un vértice, en metros.
const zoneRadiusMeters = 450.0;

const _sqrt3 = 1.7320508075688772;
const _metersPerDegree = 111320.0;

/// Longitud en metros de un grado de longitud a la latitud de Albacete.
final double _metersPerDegreeLon =
    _metersPerDegree * math.cos(albaceteCenter.latitude * math.pi / 180);

/// Centro en lat/lon del hexágono axial (q, r), pointy-top y con el radio
/// [zoneRadiusMeters]. [r] crece hacia el sur y [q] hacia el este.
LatLng zoneCenterLatLng(int q, int r) {
  final east = _sqrt3 * zoneRadiusMeters * (q + r / 2.0);
  final north = -1.5 * zoneRadiusMeters * r;
  return _offset(albaceteCenter, east, north);
}

/// Los 6 vértices del hexágono axial (q, r), a ángulos de 30 + 60·i grados.
List<LatLng> zoneVertices(int q, int r) {
  final center = zoneCenterLatLng(q, r);
  return [
    for (var i = 0; i < 6; i++)
      _offset(
        center,
        zoneRadiusMeters * math.cos(math.pi / 180 * (30 + 60 * i)),
        zoneRadiusMeters * math.sin(math.pi / 180 * (30 + 60 * i)),
      ),
  ];
}

/// Coordenadas axiales del hexágono que contiene [point], con redondeo
/// cúbico para corregir el redondeo en las fronteras.
(int, int) axialAt(LatLng point) {
  final east = (point.longitude - albaceteCenter.longitude) * _metersPerDegreeLon;
  final north = (point.latitude - albaceteCenter.latitude) * _metersPerDegree;
  final r = -north / (1.5 * zoneRadiusMeters);
  final q = east / (_sqrt3 * zoneRadiusMeters) - r / 2;
  return _axialRound(q, r);
}

/// Zona de [zones] en el hexágono que contiene [point], o null si no hay.
Zone? zoneAt(LatLng point, List<Zone> zones) {
  final (q, r) = axialAt(point);
  for (final zone in zones) {
    if (zone.q == q && zone.r == r) return zone;
  }
  return null;
}

/// Límites que contienen todos los vértices de [zones].
LatLngBounds zonesBounds(List<Zone> zones) {
  final points = [for (final zone in zones) ...zoneVertices(zone.q, zone.r)];
  if (points.isEmpty) return LatLngBounds.fromPoints([albaceteCenter]);
  return LatLngBounds.fromPoints(points);
}

/// Desplazamiento en metros (este, norte) desde [origin] a lat/lon.
LatLng _offset(LatLng origin, double east, double north) {
  return LatLng(
    origin.latitude + north / _metersPerDegree,
    origin.longitude + east / _metersPerDegreeLon,
  );
}

/// Redondeo cúbico de coordenadas axiales (q, r).
(int, int) _axialRound(double q, double r) {
  var rx = q.round();
  var ry = (-q - r).round();
  var rz = r.round();

  final dq = (rx - q).abs();
  final dr = (ry + q + r).abs();
  final dz = (rz - r).abs();

  if (dq > dr && dq > dz) {
    rx = -ry - rz;
  } else if (dr > dz) {
    ry = -rx - rz;
  } else {
    rz = -rx - ry;
  }
  return (rx, rz);
}
