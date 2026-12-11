import 'package:intl/intl.dart';

import 'dates.dart';

final _oneDecimal = NumberFormat('0.0', 'es');

/// "18,4 km" (coma decimal, como se escribe en español).
String formatKm(double km) => '${_oneDecimal.format(km)} km';

/// "1 falta", "3 faltas".
String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

/// Cuánto falta para [day] desde [now], en palabras: "Hoy", "Mañana", "En 3 días".
String relativeDay(DateTime day, DateTime now) {
  final days = dateOnly(day).difference(dateOnly(now)).inDays;
  return switch (days) {
    0 => 'Hoy',
    1 => 'Mañana',
    _ when days > 1 => 'En $days días',
    _ => 'Hace ${-days} días',
  };
}

/// Duración de una clase para el resumen: "45 min", o los segundos si no llega al minuto.
String formatLessonLength(Duration d) =>
    d.inMinutes == 0 ? '${d.inSeconds} s' : '${d.inMinutes} min';
