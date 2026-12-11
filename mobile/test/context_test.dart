import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/speaker.dart';
import 'package:lsync/features/context/context_settings.dart';

import 'helpers.dart';

Brightness brightnessOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void main() {
  testWidgets('con poca luz la app pasa a modo noche y vuelve con luz', (tester) async {
    final light = FakeLightSensor();
    await pumpApp(tester, light: light);
    await signIn(tester, 'maikol');
    expect(brightnessOf(tester), Brightness.light);

    light.emit(3);
    await tester.pumpAndSettle();
    expect(brightnessOf(tester), Brightness.dark);

    // Entre los dos umbrales no cambia: no parpadea al pasar junto a una farola.
    light.emit(25);
    await tester.pumpAndSettle();
    expect(brightnessOf(tester), Brightness.dark);

    light.emit(300);
    await tester.pumpAndSettle();
    expect(brightnessOf(tester), Brightness.light);
  });

  testWidgets('sin el modo noche automático la luz no cambia nada', (tester) async {
    final light = FakeLightSensor();
    await pumpApp(tester, light: light, prefs: {'context.autoNight': false});
    await signIn(tester, 'maikol');
    light.emit(1);
    await tester.pumpAndSettle();
    expect(brightnessOf(tester), Brightness.light);
  });

  testWidgets('el modo noche se puede apagar desde Pantalla', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pantalla'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Modo noche automático'), 200);
    await tester.tap(find.text('Modo noche automático'));
    await tester.pumpAndSettle();
    expect(container.read(contextSettingsProvider).autoNight, isFalse);
  });

  testWidgets('en marcha: botones grandes, sin temas y confirmación por voz', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('En marcha'), findsOneWidget);

    await tester.tap(find.text('Falta'));
    await tester.pump();
    // Las respuestas habladas están apagadas, pero en marcha se confirma por voz igual.
    final speaker = container.read(speakerProvider) as RecordingSpeaker;
    expect(speaker.spoken.last, startsWith('Falta anotada'));
    // Los temas de un toque no se ofrecen en marcha.
    expect(find.text('Rotondas'), findsNothing);

    // En el semáforo (segundo 50 de cada minuto) el coche está parado: vuelven los temas.
    for (var i = 0; i < 49; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Parado'), findsOneWidget);
    expect(find.text('Rotondas'), findsOneWidget);

    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();
  });
}
