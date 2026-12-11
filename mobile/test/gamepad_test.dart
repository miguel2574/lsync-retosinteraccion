import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// ¿El elemento enfocado contiene este texto?
bool focusedHas(String text) {
  final focus = FocusManager.instance.primaryFocus;
  // Un ámbito de foco (la pantalla entera) no cuenta: tiene que ser un elemento concreto.
  if (focus == null || focus is FocusScopeNode) return false;
  final element = focus.context as Element?;
  if (element == null) return false;
  return find
      .descendant(of: find.byElementPredicate((e) => e == element), matching: find.text(text))
      .evaluate()
      .isNotEmpty;
}

/// Pulsa RB hasta enfocar el elemento con [text].
Future<void> focusWithRb(WidgetTester tester, String text) async {
  for (var i = 0; i < 25 && !focusedHas(text); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonRight1);
    await tester.pumpAndSettle();
  }
  expect(focusedHas(text), isTrue, reason: 'No se llega a «$text» con RB');
}

void main() {
  testWidgets('con el mando se navega por foco, A pulsa y B vuelve atrás', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');

    await focusWithRb(tester, 'Clases futuras');
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pumpAndSettle();
    expect(find.text('Horas libres'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonB);
    await tester.pumpAndSettle();
    expect(find.text('Horas libres'), findsNothing);
    expect(find.text('Hola, Maikol'), findsOneWidget);
  });

  testWidgets('el primer botón del mando enfoca algo y se ve el marco', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, isNot(isA<FocusScopeNode>()));
    final ring = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).border?.top.width == 4,
    );
    expect(ring, findsOneWidget);
  });

  testWidgets('en la clase: A falta, X comentario, RB tema y Menú terminar', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pump();
    expect(find.textContaining('Falta anotada'), findsOneWidget);
    expect(find.textContaining('Mando: A falta'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonRight1);
    await tester.pump();
    expect(find.textContaining('· Retrovisores'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonX);
    await tester.pump();
    expect(find.textContaining('Comentario anotado'), findsOneWidget);

    // Menú abre la confirmación con «Seguir» enfocado: A no termina la clase sin querer.
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonStart);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('¿Terminar la clase?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('¿Terminar la clase?'), findsNothing);
    expect(find.text('Resumen de la clase'), findsNothing);

    // Para terminar de verdad: Menú, RB hasta «Terminar» y A.
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonStart);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonRight1);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pumpAndSettle();
    expect(find.text('Resumen de la clase'), findsOneWidget);
  });
}
