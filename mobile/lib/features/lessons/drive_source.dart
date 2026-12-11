import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../demo/demo_route.dart';
import '../accessibility/accessibility_settings.dart';
import 'harsh_brake_detector.dart';

/// Una lectura de la conducción: dónde está el coche, a qué velocidad y cuánto lleva.
class DriveSample {
  const DriveSample({
    required this.position,
    required this.speedKmh,
    required this.km,
    this.accuracyM,
  });

  final LatLng position;
  final double speedKmh;

  /// Distancia recorrida desde que empezó la clase.
  final double km;

  /// Precisión del GPS en metros (solo con GPS real).
  final double? accuracyM;
}

/// De dónde salen la posición, la velocidad y los frenazos de la clase.
abstract interface class DriveSource {
  /// `true` si son los sensores del móvil; `false` si es el recorrido de demo.
  bool get real;

  /// Pide permisos y arranca. Devuelve un mensaje si no se puede usar.
  Future<String?> start();

  Stream<DriveSample> get samples;

  /// Un evento por cada frenazo brusco detectado.
  Stream<void> get harshBrakes;

  void dispose();
}

/// Usar el GPS del móvil en la clase (si no, el recorrido de demo). Se guarda en el móvil.
final realGpsProvider = NotifierProvider<RealGpsController, bool>(RealGpsController.new);

class RealGpsController extends Notifier<bool> {
  static const _key = 'lesson.realGps';

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(_key) ?? true;

  void set(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_key, value);
    state = value;
  }
}

/// Crea la fuente de la clase: GPS del móvil o recorrido de demo. Se sustituye en los tests.
final driveSourceProvider = Provider<DriveSource Function({required bool real})>(
  (ref) =>
      ({required bool real}) => real ? DeviceDrive() : SimulatedDrive(),
);

/// Recorrido de demo por el centro de Albacete: avanza a una velocidad inventada con, cada
/// minuto, un frenazo brusco (segundo 30) y una parada de semáforo de 10 segundos (del 50 al 59).
class SimulatedDrive implements DriveSource {
  final _samples = StreamController<DriveSample>.broadcast();
  final _brakes = StreamController<void>.broadcast();
  Timer? _timer;
  int _seconds = 0;
  double _km = 0;
  double _lastSpeed = 30;

  @override
  bool get real => false;

  /// Velocidad del segundo [s] de la clase, en km/h.
  static double speedAt(int s) {
    final cycle = s % 60;
    if (cycle >= 50) return 0;
    if (cycle >= 46) return (50 - cycle) * 6.0;
    // Frenazo: 15 km/h menos de golpe respecto al segundo anterior.
    if (cycle == 30) return math.max(0, _cruise(s - 1) - 15);
    return _cruise(s);
  }

  static double _cruise(int s) => 30 + 20 * math.sin(s / 9);

  @override
  Future<String?> start() async {
    _emit();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds++;
      final speed = speedAt(_seconds);
      _km += speed / 3600;
      // Un frenazo brusco: la velocidad cae más de 10 km/h en un segundo.
      if (_lastSpeed - speed > 10) _brakes.add(null);
      _lastSpeed = speed;
      _emit();
    });
    return null;
  }

  void _emit() {
    final progress = (_km / demoRouteKm).clamp(0.0, 1.0);
    _samples.add(
      DriveSample(
        position: demoRoute[(progress * (demoRoute.length - 1)).round()],
        speedKmh: speedAt(_seconds),
        km: _km,
      ),
    );
  }

  @override
  Stream<DriveSample> get samples => _samples.stream;

  @override
  Stream<void> get harshBrakes => _brakes.stream;

  @override
  void dispose() {
    _timer?.cancel();
    _samples.close();
    _brakes.close();
  }
}

/// Los sensores del móvil: GPS (posición y velocidad, una vez por segundo) y acelerómetro
/// (para cazar los frenazos en cuanto pasan).
class DeviceDrive implements DriveSource {
  final _samples = StreamController<DriveSample>.broadcast();
  final _brakes = StreamController<void>.broadcast();
  final _detector = HarshBrakeDetector();
  final _distance = const Distance();
  StreamSubscription<Position>? _gps;
  StreamSubscription<UserAccelerometerEvent>? _accel;
  LatLng? _last;
  double _km = 0;

  @override
  bool get real => true;

  @override
  Future<String?> start() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'La ubicación del móvil está apagada.';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return 'LSync no tiene permiso para usar la ubicación.';
    }

    _gps = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        intervalDuration: const Duration(seconds: 1),
      ),
    ).listen(_onPosition, onError: (Object _) {});
    _accel = userAccelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
      final magnitude = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      if (_detector.onAcceleration(e.timestamp, magnitude)) _brakes.add(null);
    }, onError: (Object _) {});
    return null;
  }

  void _onPosition(Position p) {
    final here = LatLng(p.latitude, p.longitude);
    final last = _last;
    // Con mala precisión el punto "salta": solo cuenta la distancia si el GPS es fiable.
    if (last != null && p.accuracy <= 25) {
      _km += _distance.as(LengthUnit.Meter, last, here) / 1000;
    }
    if (last == null || p.accuracy <= 25) _last = here;
    final kmh = math.max(0.0, p.speed * 3.6);
    if (_detector.onSpeed(p.timestamp, kmh)) _brakes.add(null);
    _samples.add(DriveSample(position: here, speedKmh: kmh, km: _km, accuracyM: p.accuracy));
  }

  @override
  Stream<DriveSample> get samples => _samples.stream;

  @override
  Stream<void> get harshBrakes => _brakes.stream;

  @override
  void dispose() {
    _gps?.cancel();
    _accel?.cancel();
    _samples.close();
    _brakes.close();
  }
}
