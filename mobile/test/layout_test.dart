import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Cambia el tamaño de la pantalla (en dp) a mitad de prueba.
Future<void> resize(WidgetTester tester, double width, double height) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('en horizontal la clase pone los controles a la derecha', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Móvil de 780 x 360 dp tumbado en el soporte del salpicadero.
    tester.view.physicalSize = const Size(780 * 3, 360 * 3);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.text('Clase con Laura G.')).dx, lessThan(390));
    expect(tester.getCenter(find.text('Falta')).dx, greaterThan(390));
    expect(tester.getCenter(find.text('Terminar clase')).dx, greaterThan(390));

    await tester.tap(find.text('Falta'));
    await tester.pump();
    expect(find.textContaining('Falta anotada'), findsOneWidget);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();
  });

  testWidgets('en horizontal y en modo motricidad los dos botones van juntos', (tester) async {
    await pumpApp(tester, prefs: {'a11y.motorMode': true});
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    tester.view.physicalSize = const Size(780 * 3, 360 * 3);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    final comment = tester.getCenter(find.widgetWithText(FilledButton, 'Comentario'));
    final fault = tester.getCenter(find.widgetWithText(FilledButton, 'Falta'));
    expect(comment.dy, closeTo(fault.dy, 1));
    expect(fault.dx, greaterThan(comment.dx));

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();
  });

  testWidgets('en tablet el calendario y las horas libres van uno al lado del otro', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await resize(tester, 1024, 768);
    await tester.tap(find.text('Clases futuras'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.text('Horas libres')).dx, greaterThan(512));
    expect(tester.getCenter(find.text('Libre')).dx, lessThan(512));
  });

  testWidgets('en tablet vertical el inicio no se estira de lado a lado', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await resize(tester, 800, 1280);
    final tile = tester.getSize(
      find.ancestor(of: find.text('Clases futuras'), matching: find.byType(Material)).first,
    );
    expect(tile.width, lessThanOrEqualTo(720));
  });

  testWidgets('en horizontal el inicio va en dos columnas', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await resize(tester, 780, 360);
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.text('Hola, Maikol')).dx, lessThan(390));
    expect(tester.getCenter(find.text('Clases futuras')).dx, greaterThan(390));
    // La barra de Hablar va en la columna izquierda: la derecha queda para las acciones.
    expect(tester.getCenter(find.text('Hablar')).dx, lessThan(390));
  });

  testWidgets('en horizontal el historial va de dos en dos', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await resize(tester, 780, 360);
    await tester.tap(find.text('Historial de clases anteriores'));
    await tester.pumpAndSettle();
    final cards = find.textContaining('Realizada');
    expect(tester.getCenter(cards.at(0)).dy, closeTo(tester.getCenter(cards.at(1)).dy, 1));
  });

  testWidgets('en horizontal el login pone el formulario a la derecha', (tester) async {
    await pumpApp(tester);
    await resize(tester, 780, 360);
    expect(tester.getCenter(find.text('Iniciar sesión')).dx, lessThan(390));
    expect(tester.getCenter(find.text('Conectar')).dx, greaterThan(390));
    expect(tester.getBottomLeft(find.text('Conectar')).dy, lessThan(360));
  });
}
