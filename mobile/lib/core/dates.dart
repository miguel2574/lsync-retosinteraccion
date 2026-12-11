import 'package:intl/intl.dart';

// Requiere initializeDateFormatting('es') (se llama en main).
final _day = DateFormat("EEEE d 'de' MMMM", 'es');
final _time = DateFormat.Hm('es');
final _month = DateFormat.yMMMM('es');

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Martes 3 de octubre"
String formatDay(DateTime d) => _capitalize(_day.format(d));

/// "09:00"
String formatTime(DateTime d) => _time.format(d);

/// "09:00 – 09:45"
String formatRange(DateTime start, DateTime end) => '${formatTime(start)} – ${formatTime(end)}';

/// "Octubre de 2026"
String formatMonth(DateTime d) => _capitalize(_month.format(d));
