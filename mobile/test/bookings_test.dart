import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/palette.dart';
import 'package:lsync/demo/demo_data.dart';
import 'package:lsync/features/bookings/bookings_provider.dart';
import 'package:lsync/features/bookings/day_status.dart';
import 'package:lsync/features/bookings/models.dart';

import 'helpers.dart';

void main() {
  group('huecos', () {
    final all = demoBookings(testNow);

    test('no hay huecos hoy, en el pasado ni en fin de semana', () {
      expect(slotsOn(DateTime(2026, 11, 10), all, testNow), isEmpty);
      expect(slotsOn(DateTime(2026, 11, 3), all, testNow), isEmpty);
      expect(slotsOn(DateTime(2026, 11, 14), all, testNow), isEmpty);
    });

    test('un día laborable futuro ofrece las cuatro horas', () {
      final slots = slotsOn(DateTime(2026, 11, 11), all, testNow);
      expect([for (final s in slots) s.start.hour], [9, 10, 12, 17]);
    });

    test('las horas ya reservadas no se ofrecen', () {
      // El jueves 12 hay clase a las 12:00
      final slots = slotsOn(DateTime(2026, 11, 12), all, testNow);
      expect([for (final s in slots) s.start.hour], [9, 10, 17]);
    });
  });

  group('estados del calendario', () {
    test('cada estado tiene su nombre y su color, todos distintos', () {
      expect([for (final s in DayStatus.values) s.label], ['Libre', 'Reservada', 'Realizada']);
      expect({for (final s in DayStatus.values) s.colorIn(LsPalette.standard)}.length, 3);
    });
  });

  testWidgets('el alumno reserva una clase con confirmación', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    final before = container.read(bookingsProvider).length;

    await tester.tap(find.text('Clases futuras'));
    await tester.pumpAndSettle();
    expect(find.text('Noviembre de 2026'), findsOneWidget);
    expect(find.text('Libre'), findsOneWidget);
    expect(find.text('Reservada'), findsOneWidget);
    expect(find.text('Realizada'), findsOneWidget);

    // Está seleccionado el miércoles 11, con horas libres (bajo el calendario)
    await tester.ensureVisible(find.text('10:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00'));
    await tester.pumpAndSettle();
    expect(find.text('¿Reservar esta clase?'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(container.read(bookingsProvider).length, before);

    await tester.tap(find.text('10:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reservar'));
    await tester.pumpAndSettle();

    final bookings = container.read(bookingsProvider);
    expect(bookings.length, before + 1);
    expect(bookings.last.student, 'Maikol');
    expect(bookings.last.status, BookingStatus.booked);
    expect(find.textContaining('Clase reservada'), findsOneWidget);
    // La hora reservada ya no se ofrece
    expect(find.widgetWithText(FilledButton, '10:00'), findsNothing);
  });

  testWidgets('el historial del alumno enseña sus clases realizadas', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await tester.tap(find.text('Historial de clases anteriores'));
    await tester.pumpAndSettle();
    expect(find.text('Historial de clases'), findsOneWidget);
    expect(find.text('18,4 km'), findsOneWidget);
    expect(find.text('2 faltas'), findsOneWidget);
    expect(find.text('3 comentarios'), findsOneWidget);
    // Singular cuando es una sola
    expect(find.text('1 falta'), findsOneWidget);
    // Las de otro alumno no salen
    expect(find.text('17,9 km'), findsNothing);
  });

  testWidgets('la agenda del profesor lista las clases del día seleccionado', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Mis próximas clases'));
    await tester.pumpAndSettle();
    // Hoy tiene la clase de Laura a las 17:00
    expect(find.text('Laura G.'), findsOneWidget);
    expect(find.text('17:00 – 17:45'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('Jueves 12 de noviembre')));
    await tester.pumpAndSettle();
    expect(find.text('12:00 – 12:45'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('Viernes 13 de noviembre')));
    await tester.pumpAndSettle();
    expect(find.text('No tienes clases este día.'), findsOneWidget);
  });
}
