import 'package:flutter/material.dart' show IconData, Icons;

import '../core/user.dart';
import '../features/bookings/models.dart';
import '../features/lessons/models.dart';

/// Datos de demo: la app no tiene servidor. Todo es relativo a la fecha actual.
const demoSchoolName = 'Autoescuela Pepe';
const demoPassword = 'demo';

const demoStudent = AppUser(id: 'maikol', name: 'Maikol', role: Role.student);
const demoInstructor = AppUser(id: 'pepe', name: 'Pepe M.', role: Role.instructor);
const demoUsers = [demoStudent, demoInstructor];

/// Horas a las que el profesor da clase (clases de 45 minutos).
const slotHours = [9, 10, 12, 17];
const lessonMinutes = 45;

/// Clases que compró el alumno de demo en su bono.
const demoBonoClasses = 11;

DateTime _at(DateTime today, int days, int hour) =>
    DateTime(today.year, today.month, today.day + days, hour);

Booking _booking(
  String id,
  String student,
  DateTime start,
  BookingStatus status, {
  double km = 0,
  int faults = 0,
  int comments = 0,
}) => Booking(
  id: id,
  student: student,
  instructor: demoInstructor.name,
  start: start,
  end: start.add(const Duration(minutes: lessonMinutes)),
  status: status,
  km: km,
  faults: faults,
  comments: comments,
);

List<Booking> demoBookings(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    _booking(
      'h1',
      'Maikol',
      _at(today, -3, 17),
      BookingStatus.done,
      km: 18.4,
      faults: 2,
      comments: 3,
    ),
    _booking(
      'h2',
      'Maikol',
      _at(today, -10, 10),
      BookingStatus.done,
      km: 15.1,
      faults: 1,
      comments: 2,
    ),
    _booking(
      'h3',
      'Maikol',
      _at(today, -17, 9),
      BookingStatus.done,
      km: 12.7,
      faults: 3,
      comments: 1,
    ),
    _booking(
      'h4',
      'Maikol',
      _at(today, -24, 12),
      BookingStatus.done,
      km: 16.0,
      faults: 0,
      comments: 2,
    ),
    _booking(
      'h5',
      'Laura G.',
      _at(today, -5, 12),
      BookingStatus.done,
      km: 17.9,
      faults: 2,
      comments: 1,
    ),
    _booking('b1', 'Maikol', _at(today, 4, 10), BookingStatus.booked),
    // La de hoy por la tarde: el profesor ve el aviso de que tiene clase hoy.
    _booking('b2', 'Laura G.', _at(today, 0, 17), BookingStatus.booked),
    _booking('b3', 'Laura G.', _at(today, 2, 12), BookingStatus.booked),
    _booking('b4', 'Ana R.', _at(today, 6, 9), BookingStatus.booked),
  ];
}

class Notice {
  const Notice({
    required this.title,
    required this.body,
    required this.when,
    required this.icon,
    this.unread = false,
  });

  final String title;
  final String body;
  final String when;
  final IconData icon;
  final bool unread;
}

const demoNotices = [
  Notice(
    title: 'Tu próxima clase está reservada',
    body: 'Clase práctica con Pepe M. en 4 días a las 10:00',
    when: 'Hace 5 minutos',
    icon: Icons.schedule,
    unread: true,
  ),
  Notice(
    title: 'Ya puedes ver tu recorrido',
    body: 'Clase de hace 3 días: 2 faltas y 3 comentarios',
    when: 'Hace 3 días',
    icon: Icons.route_outlined,
    unread: true,
  ),
  Notice(
    title: 'Clase reservada',
    body: 'La autoescuela te ha reservado una clase con Pepe M.',
    when: 'Hace 4 días',
    icon: Icons.event_outlined,
  ),
  Notice(
    title: 'Se han añadido clases a tu bono',
    body: 'Te quedan 6 clases',
    when: 'Hace 1 semana',
    icon: Icons.confirmation_number_outlined,
  ),
];

const demoInstructorNotices = [
  Notice(
    title: 'Hoy tienes clase a las 17:00',
    body: 'Clase práctica con Laura G.',
    when: 'Hace 5 minutos',
    icon: Icons.schedule,
    unread: true,
  ),
  Notice(
    title: 'Nueva reserva',
    body: 'Ana R. ha reservado una clase dentro de 6 días a las 9:00',
    when: 'Hace 1 día',
    icon: Icons.event_available_outlined,
    unread: true,
  ),
  Notice(
    title: 'Recorrido guardado',
    body: 'La clase de Laura G. ya está en su historial',
    when: 'Hace 5 días',
    icon: Icons.route_outlined,
  ),
  Notice(
    title: 'Has actualizado tu horario de clases',
    body: 'Horario actualizado',
    when: 'Hace 1 semana',
    icon: Icons.edit_calendar_outlined,
  ),
];

const _demoFaults = [
  ('Retrovisores', 'No ha mirado el retrovisor antes de cambiar de carril en la avenida.'),
  ('Frenado', 'Frenada tarde al llegar al paso de peatones.'),
  ('Intermitentes', 'Ha puesto el intermitente después de empezar a girar.'),
  ('Señales', 'No ha respetado el ceda el paso de la calle Mayor.'),
];

const _demoComments = [
  ('Rotondas', 'Muy bien la incorporación a la rotonda, buena velocidad.'),
  ('Velocidad', 'Buen control de la velocidad en la zona de 30.'),
  ('Incorporación', 'Incorporación a la circunvalación segura y a buen ritmo.'),
];

/// Resumen de una clase del historial. Las clases dadas en la app guardan el suyo; las de la
/// demo lo construyen a partir de sus cifras, con anotaciones de ejemplo.
LessonResult lessonResultOf(Booking b) {
  if (b.result != null) return b.result!;
  final seed = b.id.codeUnits.fold(0, (a, c) => a + c);
  final notes = [
    for (var i = 0; i < b.faults; i++)
      (EventKind.fault, _demoFaults[(seed + i) % _demoFaults.length]),
    for (var i = 0; i < b.comments; i++)
      (EventKind.comment, _demoComments[(seed + i) % _demoComments.length]),
  ];
  final events = [
    for (final (i, (kind, (topic, note))) in notes.indexed)
      // Repartidas a lo largo de los 45 minutos
      LessonEvent(
        kind: kind,
        at: Duration(minutes: 4 + (i * 17 + seed) % 38, seconds: (seed * (i + 3)) % 60),
        topic: topic,
        note: note,
      ),
  ]..sort((a, c) => a.at.compareTo(c.at));
  return LessonResult(
    duration: b.end.difference(b.start),
    km: b.km,
    events: events,
    harshBrakes: (seed + b.faults) % 3,
  );
}
