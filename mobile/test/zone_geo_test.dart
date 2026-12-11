import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lsync/core/map.dart';
import 'package:lsync/demo/demo_progress.dart';
import 'package:lsync/features/progress/zone_geo.dart';

void main() {
  group('zoneCenterLatLng', () {
    test('el centro del hexágono (0, 0) es Albacete', () {
      expect(zoneCenterLatLng(0, 0), albaceteCenter);
    });

    test('los centros vecinos están a sqrt(3) * R metros (±5 m)', () {
      const distance = Distance();
      final center = zoneCenterLatLng(0, 0);
      const neighbours = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, -1), (-1, 1)];
      final expected = math.sqrt(3) * zoneRadiusMeters;

      for (final (q, r) in neighbours) {
        final meters = distance(center, zoneCenterLatLng(q, r));
        expect(meters, closeTo(expected, 5), reason: 'centro ($q, $r)');
      }
    });

    test('el r axial crece hacia el sur', () {
      expect(zoneCenterLatLng(0, 1).latitude, lessThan(albaceteCenter.latitude));
      expect(zoneCenterLatLng(0, -1).latitude, greaterThan(albaceteCenter.latitude));
    });
  });

  group('axialAt', () {
    test('cada zona de demo se encuentra desde su centro', () {
      for (final zone in demoZones) {
        final found = zoneAt(zoneCenterLatLng(zone.q, zone.r), demoZones);
        expect(found, same(zone), reason: zone.id);
      }
    });

    test('un punto al 90 % del radio hacia cualquier vértice sigue en la zona', () {
      for (final zone in demoZones) {
        final center = zoneCenterLatLng(zone.q, zone.r);
        for (final vertex in zoneVertices(zone.q, zone.r)) {
          final point = LatLng(
            center.latitude + (vertex.latitude - center.latitude) * 0.9,
            center.longitude + (vertex.longitude - center.longitude) * 0.9,
          );
          expect(axialAt(point), (zone.q, zone.r), reason: zone.id);
        }
      }
    });

    test('un punto lejos de todas las zonas no pertenece a ninguna', () {
      expect(zoneAt(const LatLng(38.5, -1.5), demoZones), isNull);
    });
  });

  group('zoneVertices y zonesBounds', () {
    test('cada hexágono tiene 6 vértices a R del centro', () {
      final distance = const Distance();
      for (final zone in demoZones) {
        final center = zoneCenterLatLng(zone.q, zone.r);
        final vertices = zoneVertices(zone.q, zone.r);

        expect(vertices, hasLength(6));
        for (final vertex in vertices) {
          expect(distance(center, vertex), closeTo(zoneRadiusMeters, 1));
        }
      }
    });

    test('los límites contienen todos los vértices de demo', () {
      final bounds = zonesBounds(demoZones);

      for (final zone in demoZones) {
        for (final vertex in zoneVertices(zone.q, zone.r)) {
          expect(bounds.contains(vertex), isTrue, reason: zone.id);
        }
      }
    });
  });
}
