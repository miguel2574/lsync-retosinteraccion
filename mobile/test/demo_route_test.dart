import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lsync/demo/demo_route.dart';
import 'package:lsync/demo/demo_streets.dart';

void main() {
  const distance = Distance();

  test('el recorrido de la clase va por calles y es una vuelta', () {
    // Trazado de OSRM: muchos puntos, no unas pocas rectas.
    expect(lessonStreets.length, greaterThan(50));
    expect(distance.as(LengthUnit.Meter, lessonStreets.first, lessonStreets.last), lessThan(50));
    expect(demoRouteKm, greaterThan(3));
  });

  test('resample reparte los puntos cada 20 m sin cambiar los extremos', () {
    expect(demoRoute.first, lessonStreets.first);
    expect(demoRoute.last, lessonStreets.last);
    for (var i = 1; i < demoRoute.length; i++) {
      // En línea recta nunca más del paso (en las curvas, algo menos).
      expect(distance.as(LengthUnit.Meter, demoRoute[i - 1], demoRoute[i]), lessThanOrEqualTo(21));
    }
    expect(demoRoute.length, closeTo(demoRouteKm * 1000 / 20, 3));
  });

  test('resample de una recta añade los puntos intermedios', () {
    const a = LatLng(38.99, -1.85);
    const b = LatLng(38.99, -1.84); // unos 865 m al este
    final points = resample([a, b], 100);
    expect(points.length, 10);
    expect(points.first, a);
    expect(points.last, b);
  });
}
