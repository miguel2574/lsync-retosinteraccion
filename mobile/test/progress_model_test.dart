import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/demo/demo_progress.dart';
import 'package:lsync/features/progress/models.dart';
import 'package:lsync/features/progress/zone_geo.dart';

void main() {
  // ---------------------------------------------------------------------------
  // ZoneLevel.from() — reglas en orden
  // ---------------------------------------------------------------------------

  group('ZoneLevel.from', () {
    test('sin clases es unvisited, aunque haya faltas', () {
      expect(ZoneLevel.from(0, 0), ZoneLevel.unvisited);
      expect(ZoneLevel.from(0, 3), ZoneLevel.unvisited);
    });

    test('una falta por clase y media o más es faults', () {
      expect(ZoneLevel.from(2, 3), ZoneLevel.faults);
    });

    test('menos de 1.5 faltas por clase y pocas clases es low', () {
      expect(ZoneLevel.from(2, 2), ZoneLevel.low);
    });

    test('tres clases o más sin exceso de faltas es mastered', () {
      expect(ZoneLevel.from(3, 4), ZoneLevel.mastered);
    });

    test('muchas faltas gana a mastered', () {
      expect(ZoneLevel.from(3, 5), ZoneLevel.faults);
    });
  });

  // ---------------------------------------------------------------------------
  // Datos de demo
  // ---------------------------------------------------------------------------

  test('la demo tiene 19 zonas con 5 dominadas, 3 con faltas, 6 low y 5 sin visitar', () {
    int count(ZoneLevel level) => demoZones.where((zone) => zone.level == level).length;

    expect(demoZones, hasLength(19));
    expect(count(ZoneLevel.mastered), 5);
    expect(count(ZoneLevel.faults), 3);
    expect(count(ZoneLevel.low), 6);
    expect(count(ZoneLevel.unvisited), 5);
  });

  test('los ids y las coordenadas de las zonas son únicos', () {
    final ids = demoZones.map((zone) => zone.id).toSet();
    final coords = demoZones.map((zone) => '${zone.q},${zone.r}').toSet();

    expect(ids, hasLength(demoZones.length));
    expect(coords, hasLength(demoZones.length));
  });

  test('cada recorrido va por calles reales y solo pasa por zonas visitadas', () {
    expect(demoRoutes, hasLength(3));
    for (final route in demoRoutes) {
      // Trazado por calles: muchos puntos, no unas pocas rectas entre centros de zona.
      expect(route.length, greaterThan(20));
      for (final point in route) {
        final zone = zoneAt(point, demoZones);
        expect(zone, isNotNull, reason: 'punto fuera de la cuadrícula: $point');
        expect(zone!.level, isNot(ZoneLevel.unvisited), reason: '${zone.name} sin visitar');
      }
    }
  });
}
