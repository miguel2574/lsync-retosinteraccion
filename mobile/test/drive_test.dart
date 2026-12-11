import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/lessons/drive_source.dart';

import 'helpers.dart';

void main() {
  test('la velocidad de demo frena de golpe en el segundo 30 y para en el semáforo', () {
    for (final minute in [0, 60, 120, 180, 240]) {
      final drop = SimulatedDrive.speedAt(minute + 29) - SimulatedDrive.speedAt(minute + 30);
      expect(drop, greaterThan(10), reason: 'minuto ${minute ~/ 60}');
    }
    expect(SimulatedDrive.speedAt(55), 0);
    expect(SimulatedDrive.speedAt(48), 12);
  });

  testWidgets('el frenazo se avisa y el resumen enseña el recorrido y dónde fue la falta', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('Falta'));
    await tester.pump();

    // Frenazo brusco del recorrido de demo (segundo 30).
    for (var i = 0; i < 27; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.textContaining('Frenazo brusco detectado'), findsOneWidget);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen de la clase'), findsOneWidget);
    expect(find.byKey(const Key('summary-map')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Mapa del recorrido de la clase con 1 falta')),
      findsOneWidget,
    );
  });
}
