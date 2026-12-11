import '../lessons/models.dart';

enum BookingStatus { booked, done }

/// Hueco libre de un profesor.
class Slot {
  const Slot({required this.instructor, required this.start, required this.end});

  final String instructor;
  final DateTime start;
  final DateTime end;
}

/// Clase reservada (próxima) o realizada (historial, con su resumen).
class Booking {
  const Booking({
    required this.id,
    required this.student,
    required this.instructor,
    required this.start,
    required this.end,
    required this.status,
    this.km = 0,
    this.faults = 0,
    this.comments = 0,
    this.result,
  });

  final String id;
  final String student;
  final String instructor;
  final DateTime start;
  final DateTime end;
  final BookingStatus status;
  final double km;
  final int faults;
  final int comments;

  /// Resumen completo de la clase, si se dio en la app (las de la demo lo generan aparte).
  final LessonResult? result;

  Map<String, Object?> toJson() => {
    'id': id,
    'student': student,
    'instructor': instructor,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'status': status.name,
    'km': km,
    'faults': faults,
    'comments': comments,
    'result': result?.toJson(),
  };

  factory Booking.fromJson(Map<String, Object?> j) => Booking(
    id: j['id']! as String,
    student: j['student']! as String,
    instructor: j['instructor']! as String,
    start: DateTime.parse(j['start']! as String),
    end: DateTime.parse(j['end']! as String),
    status: BookingStatus.values.byName(j['status']! as String),
    km: (j['km'] as num? ?? 0).toDouble(),
    faults: j['faults'] as int? ?? 0,
    comments: j['comments'] as int? ?? 0,
    result: j['result'] == null
        ? null
        : LessonResult.fromJson((j['result']! as Map).cast<String, Object?>()),
  );
}
