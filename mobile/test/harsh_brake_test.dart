import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/lessons/harsh_brake_detector.dart';

void main() {
  final t0 = DateTime(2026, 12, 8, 17);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('GPS: de 50 a 35 km/h en un segundo es un frenazo; de 50 a 45 no', () {
    final d = HarshBrakeDetector();
    expect(d.onSpeed(at(0), 50), isFalse);
    expect(d.onSpeed(at(1000), 45), isFalse); // 1,4 m/s²: frenada normal
    expect(d.onSpeed(at(2000), 30), isTrue); // 4,2 m/s²
  });

  test('no cuenta dos veces el mismo frenazo', () {
    final d = HarshBrakeDetector();
    d.onSpeed(at(0), 60);
    expect(d.onSpeed(at(1000), 45), isTrue);
    expect(d.onSpeed(at(2000), 30), isFalse); // dentro de los 3 s de espera
    expect(d.onSpeed(at(5000), 30), isFalse);
    expect(d.onSpeed(at(6000), 15), isTrue);
  });

  test('acelerómetro: un pico mantenido mientras se frena es un frenazo', () {
    final d = HarshBrakeDetector();
    d.onSpeed(at(0), 40);
    d.onSpeed(at(1000), 37); // está frenando, pero el GPS aún no lo ve brusco
    expect(d.onAcceleration(at(1100), 5), isFalse);
    expect(d.onAcceleration(at(1300), 5), isFalse);
    expect(d.onAcceleration(at(1550), 5), isTrue); // 450 ms por encima del umbral
  });

  test('acelerómetro: un bache (pico corto o sin frenar) no cuenta', () {
    final d = HarshBrakeDetector();
    d.onSpeed(at(0), 40);
    d.onSpeed(at(1000), 41); // no está frenando
    expect(d.onAcceleration(at(1100), 8), isFalse);
    expect(d.onAcceleration(at(1700), 8), isFalse);

    final e = HarshBrakeDetector();
    e.onSpeed(at(0), 40);
    e.onSpeed(at(1000), 37);
    expect(e.onAcceleration(at(1100), 8), isFalse);
    expect(e.onAcceleration(at(1200), 1), isFalse); // el pico se acaba enseguida
    expect(e.onAcceleration(at(1600), 8), isFalse);
  });

  test('lecturas del GPS muy separadas no se comparan', () {
    final d = HarshBrakeDetector();
    d.onSpeed(at(0), 60);
    expect(d.onSpeed(at(10000), 0), isFalse);
  });
}
