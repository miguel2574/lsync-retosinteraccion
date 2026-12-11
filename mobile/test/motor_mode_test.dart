import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/widgets.dart';

import 'helpers.dart';

/// Entra como Pepe y empieza la clase de hoy. La clase en curso tiene un reloj:
/// no se puede esperar a que la pantalla "se asiente".
Future<void> _startLesson(WidgetTester tester) async {
  await signIn(tester, 'pepe');
  await tester.tap(find.text('Iniciar clase'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Comenzar clase'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Termina la clase para que no quede el reloj en marcha.
Future<void> _finishLesson(WidgetTester tester) async {
  await tester.tap(find.text('Terminar clase'));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Terminar'));
  await tester.pumpAndSettle();
}

/// Faltas que marca el panel de datos de la clase.
int _faults(WidgetTester tester) {
  final stat = tester.widget<StatValue>(find.widgetWithText(StatValue, 'Faltas'));
  return int.parse(stat.value);
}

/// Pulsa una tecla física y deja que la pantalla se redibuje.
Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void main() {
  const motorPrefs = {'a11y.motorMode': true};

  testWidgets('el modo motricidad quita el recorrido y agranda los botones', (tester) async {
    await pumpApp(tester, prefs: motorPrefs);
    await _startLesson(tester);

    expect(find.byKey(const Key('route')), findsNothing);
    final comment = tester.getSize(find.widgetWithText(FilledButton, 'Comentario'));
    final fault = tester.getSize(find.widgetWithText(FilledButton, 'Falta'));
    expect(comment.height, greaterThanOrEqualTo(160));
    expect(fault.height, greaterThanOrEqualTo(160));

    await _finishLesson(tester);
  });

  testWidgets('las teclas de volumen anotan falta y comentario', (tester) async {
    await pumpApp(tester, prefs: motorPrefs);
    await _startLesson(tester);

    await _press(tester, LogicalKeyboardKey.audioVolumeDown);
    expect(_faults(tester), 1);
    expect(find.textContaining('Falta anotada'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await _press(tester, LogicalKeyboardKey.audioVolumeUp);
    expect(find.textContaining('Comentario anotado'), findsOneWidget);

    await _finishLesson(tester);
  });

  testWidgets('dos toques seguidos cuentan una sola falta (antirrebote)', (tester) async {
    await pumpApp(tester, prefs: motorPrefs);
    await _startLesson(tester);

    await tester.tap(find.text('Falta'));
    await tester.pump();
    await tester.tap(find.text('Falta'));
    await tester.pump();
    expect(_faults(tester), 1);

    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Falta'));
    await tester.pump();
    expect(_faults(tester), 2);

    await _finishLesson(tester);
  });

  testWidgets('con el diálogo de terminar abierto las teclas no anotan', (tester) async {
    await pumpApp(tester, prefs: motorPrefs);
    await _startLesson(tester);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('¿Terminar la clase?'), findsOneWidget);

    await _press(tester, LogicalKeyboardKey.audioVolumeDown);
    expect(_faults(tester), 0);
    expect(find.textContaining('Falta anotada'), findsNothing);

    await tester.tap(find.text('Seguir'));
    await tester.pump(const Duration(milliseconds: 500));

    await _finishLesson(tester);
  });

  testWidgets('sin modo motricidad la tecla no anota y se ve el recorrido', (tester) async {
    await pumpApp(tester);
    await _startLesson(tester);

    expect(find.byKey(const Key('route')), findsOneWidget);

    await _press(tester, LogicalKeyboardKey.audioVolumeDown);
    expect(_faults(tester), 0);
    expect(find.textContaining('Falta anotada'), findsNothing);

    await _finishLesson(tester);
  });
}
