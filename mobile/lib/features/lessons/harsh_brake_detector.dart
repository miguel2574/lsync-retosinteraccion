/// Detecta frenazos bruscos con dos sensores del móvil:
///
/// * **GPS:** la velocidad cae más de [gpsDecel] m/s² entre dos lecturas (unos 11 km/h en un
///   segundo). Es fiable pero llega una vez por segundo.
/// * **Acelerómetro:** la aceleración (sin la gravedad) supera [accelPeak] m/s² durante al menos
///   [accelHold], y además la velocidad del GPS está bajando. Reacciona antes que el GPS; la
///   condición de la velocidad descarta baches y golpes al móvil, que también dan picos.
///
/// Los umbrales (unos 0,3–0,4 g) son los que usan las cajas negras de seguros y flotas para
/// marcar una frenada brusca. Tras un frenazo se ignoran los siguientes [cooldown] para no
/// contar el mismo dos veces.
class HarshBrakeDetector {
  HarshBrakeDetector({
    this.gpsDecel = 3.0,
    this.accelPeak = 3.5,
    this.accelHold = const Duration(milliseconds: 400),
    this.cooldown = const Duration(seconds: 3),
  });

  final double gpsDecel;
  final double accelPeak;
  final Duration accelHold;
  final Duration cooldown;

  DateTime? _lastSpeedAt;
  double? _lastSpeedMs;
  bool _slowingDown = false;
  DateTime? _peakSince;
  DateTime? _lastBrake;

  /// Nueva velocidad del GPS, en km/h. Devuelve `true` si es un frenazo brusco.
  bool onSpeed(DateTime at, double kmh) {
    final ms = kmh / 3.6;
    final prevAt = _lastSpeedAt;
    final prev = _lastSpeedMs;
    _lastSpeedAt = at;
    _lastSpeedMs = ms;
    if (prevAt == null || prev == null) return false;
    final dt = at.difference(prevAt).inMilliseconds / 1000;
    if (dt <= 0 || dt > 3) return false; // lecturas demasiado separadas: no se puede saber
    _slowingDown = ms < prev - 0.3;
    return (prev - ms) / dt >= gpsDecel && _register(at);
  }

  /// Nueva lectura del acelerómetro: módulo de la aceleración sin la gravedad, en m/s².
  /// Devuelve `true` si es un frenazo brusco.
  bool onAcceleration(DateTime at, double magnitude) {
    if (magnitude < accelPeak) {
      _peakSince = null;
      return false;
    }
    final since = _peakSince ??= at;
    return _slowingDown && at.difference(since) >= accelHold && _register(at);
  }

  bool _register(DateTime at) {
    final last = _lastBrake;
    if (last != null && at.difference(last) < cooldown) return false;
    _lastBrake = at;
    _peakSince = null;
    return true;
  }
}
