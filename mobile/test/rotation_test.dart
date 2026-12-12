import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Girar el móvil en plena clase (y la clase en una tablet) no puede romper la pantalla.
void main() {
  Future<void> startLesson(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    await pumpApp(tester, prefs: {'lesson.realGps': false, ...prefs});
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
  }

  Future<void> resize(WidgetTester tester, Size dp) async {
    tester.view.physicalSize = dp * 3;
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  }

  for (final motor in [false, true]) {
    testWidgets('girar en plena clase${motor ? ' (motricidad)' : ''}', (tester) async {
      await startLesson(tester, prefs: {if (motor) 'a11y.motorMode': true});
      if (!motor) {
        await tester.tap(find.text('Falta'));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(tester.takeException(), isNull);
      await resize(tester, const Size(780, 360));
      expect(tester.takeException(), isNull, reason: 'al girar a horizontal');
      expect(find.text('Terminar clase'), findsOneWidget);
      await resize(tester, const Size(360, 780));
      expect(tester.takeException(), isNull, reason: 'al volver a vertical');
      await resize(tester, const Size(780, 360));
      expect(tester.takeException(), isNull, reason: 'segundo giro');
    });
  }

  testWidgets('en tablet horizontal las baldosas del inicio ocupan todo el alto', (tester) async {
    await pumpApp(tester);
    tester.view.physicalSize = const Size(1280, 800) * 3;
    await tester.pumpAndSettle();
    await signIn(tester, 'pepe');
    final tile = find.ancestor(of: find.text('Iniciar clase'), matching: find.byType(InkWell));
    expect(tester.getSize(tile.first).height, greaterThan(250));
    expect(tester.takeException(), isNull);
  });

  testWidgets('con el móvil tumbado las baldosas siguen compactas', (tester) async {
    await pumpApp(tester);
    tester.view.physicalSize = const Size(780, 360) * 3;
    await tester.pumpAndSettle();
    await signIn(tester, 'pepe');
    final tile = find.ancestor(of: find.text('Iniciar clase'), matching: find.byType(InkWell));
    expect(tester.getSize(tile.first).height, lessThan(200));
  });

  for (final size in const [Size(1280, 800), Size(800, 1280)]) {
    testWidgets('clase en tablet ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await startLesson(tester);
      await resize(tester, size);
      await tester.tap(find.text('Falta'));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
