import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lsync/app.dart';
import 'package:lsync/core/clock.dart';
import 'package:lsync/core/listener.dart';
import 'package:lsync/core/map.dart';
import 'package:lsync/core/speaker.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/context/context_settings.dart';
import 'package:lsync/features/lessons/drive_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Martes 10 de noviembre de 2026, a mediodía: fija para que los huecos no cambien.
final testNow = DateTime(2026, 11, 10, 12);

/// [heightDp]: alto de la pantalla; subirlo evita tener que desplazar listas largas.
/// [prefs]: valores iniciales simulados para SharedPreferences.
/// [listener]: micrófono simulado; por defecto no oye nada.
/// [light]: sensor de luz simulado; por defecto no emite.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  double heightDp = 800,
  Map<String, Object> prefs = const {},
  SpeechListener? listener,
  LightSensor? light,
}) async {
  await initializeDateFormatting('es');
  // Móvil de 360 dp de ancho
  tester.view.physicalSize = Size(1080, heightDp * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  final sharedPreferences = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(testNow),
      sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      speakerProvider.overrideWithValue(RecordingSpeaker()),
      speechListenerProvider.overrideWithValue(listener ?? FakeListener(const [])),
      lightSensorProvider.overrideWithValue(light ?? FakeLightSensor()),
      // Sin GPS en los tests: siempre el recorrido de demo.
      driveSourceProvider.overrideWithValue(({required bool real}) => SimulatedDrive()),
      mapTileUrlProvider.overrideWithValue(null),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LSyncApp()));
  await tester.pumpAndSettle();
  return container;
}

/// Pasa por el login con un usuario de demo.
Future<void> signIn(WidgetTester tester, String user) async {
  await tester.enterText(find.widgetWithText(TextField, 'Usuario'), user);
  await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'demo');
  await tester.tap(find.text('Conectar'));
  await tester.pumpAndSettle();
}
