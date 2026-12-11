import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/bookings/bookings_provider.dart';
import 'package:lsync/features/bookings/models.dart';
import 'package:lsync/features/lessons/models.dart';

import 'helpers.dart';

void main() {
  test('el resumen cuenta faltas y comentarios y calcula la velocidad media', () {
    const result = LessonResult(
      duration: Duration(minutes: 30),
      km: 15,
      events: [
        LessonEvent(kind: EventKind.fault, at: Duration(minutes: 3)),
        LessonEvent(kind: EventKind.comment, at: Duration(minutes: 5)),
        LessonEvent(kind: EventKind.fault, at: Duration(minutes: 9)),
      ],
    );
    expect(result.faults, 2);
    expect(result.comments, 1);
    expect(result.averageSpeed, 30);
    expect(formatElapsed(const Duration(minutes: 3, seconds: 7)), '03:07');
  });

  testWidgets('el profesor da una clase de principio a fin', (tester) async {
    // Alta para que el resumen quepa entero con su mapa.
    final container = await pumpApp(tester, heightDp: 1400);
    await signIn(tester, 'pepe');

    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar clase'), findsOneWidget);
    expect(find.text('El alumno no ha venido'), findsOneWidget);

    await tester.tap(find.text('Comenzar clase'));
    // La clase en curso tiene un reloj: no se puede esperar a que "se asiente"
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Clase con Laura G.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Falta'));
    await tester.pump();
    expect(find.textContaining('Falta anotada'), findsOneWidget);
    await tester.tap(find.text('Comentario'));
    await tester.pump();
    expect(find.textContaining('Comentario anotado'), findsOneWidget);

    // Terminar pide confirmación y "Seguir" no termina
    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('¿Terminar la clase?'), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Resumen de la clase'), findsNothing);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen de la clase'), findsOneWidget);
    expect(find.text('Falta'), findsOneWidget);
    expect(find.text('Comentario'), findsOneWidget);

    final done = container.read(bookingsProvider).firstWhere((b) => b.id == 'b2');
    expect(done.status, BookingStatus.done);
    expect(done.faults, 1);
    expect(done.comments, 1);

    await tester.tap(find.text('Volver al inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Pepe M.'), findsOneWidget);
  });

  testWidgets('"El alumno no ha venido" cierra la clase sin empezar', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('El alumno no ha venido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar clase'));
    await tester.pumpAndSettle();

    expect(find.text('Hola, Pepe M.'), findsOneWidget);
    expect(find.text('Clase cerrada sin empezar.'), findsOneWidget);
    expect(
      container.read(bookingsProvider).firstWhere((b) => b.id == 'b2').status,
      BookingStatus.booked,
    );
  });

  testWidgets('la clase en curso muestra el recorrido sobre el mapa', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final route = find.byKey(const Key('route'));
    expect(route, findsOneWidget);
    expect(find.descendant(of: route, matching: find.byType(FlutterMap)), findsOneWidget);
    expect(find.byType(PolylineLayer), findsOneWidget);
    expect(find.byType(MarkerLayer), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Velocidad: ')), findsOneWidget);

    // Termina la clase para que no quede el reloj en marcha.
    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();
  });

  testWidgets('el aviso de la clase sale al anotar y se puede etiquetar con un tema', (
    tester,
  ) async {
    // Sin adaptar a la marcha: en marcha los temas se esconden (lo prueba context_test).
    final container = await pumpApp(tester, prefs: {'context.adaptToDriving': false});
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('anotad'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Falta'));
    await tester.pump();
    expect(find.textContaining('Falta anotada'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Rotondas'));
    await tester.pump();
    expect(find.textContaining('· Rotondas'), findsOneWidget);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();

    final done = container.read(bookingsProvider).firstWhere((b) => b.id == 'b2');
    expect(done.result!.events.single.topic, 'Rotondas');
    expect(find.textContaining('Rotondas'), findsOneWidget);
  });

  testWidgets('el botón de Falta tiene un tamaño cómodo', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final size = tester.getSize(find.widgetWithText(FilledButton, 'Falta'));
    expect(size.height, greaterThanOrEqualTo(48));
    // Salimos de la clase para que no quede el reloj en marcha
    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();
  });
}
