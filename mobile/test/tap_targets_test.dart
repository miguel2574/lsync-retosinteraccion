import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';
import 'package:lsync/features/bookings/month_calendar.dart';

import 'helpers.dart';

const _settingsMenus = ['Texto y lectura', 'Pantalla', 'Botones y motricidad', 'Color', 'Voz'];

Future<void> _checkTargets(WidgetTester tester, String screen) async {
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: 'Objetivos táctiles de $screen (mínimo 48 dp)',
  );
}

/// `tester.pageBack()` busca el tooltip «Back», que no existe con la app en
/// español; se vuelve con el `Navigator` directamente.
Future<void> _goBack(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
}

Future<void> _openLogin(WidgetTester tester) async {
  await _checkTargets(tester, 'inicio de sesión');
}

Future<void> _login(WidgetTester tester, String user) async {
  await tester.enterText(find.widgetWithText(TextField, 'Usuario'), user);
  await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'demo');
  await tester.tap(find.text('Conectar'));
  await tester.pumpAndSettle();
  await _checkTargets(tester, 'inicio');
}

/// En un móvil de 360 dp las 7 columnas del calendario deben medir 48 dp.
/// Los dos primeros `InkWell` son los botones de mes anterior y siguiente.
void _expectCalendarCells(WidgetTester tester) {
  final cells = find.descendant(of: find.byType(MonthCalendar), matching: find.byType(InkWell));
  final dayCells = <Finder>[for (var i = 2; i < cells.evaluate().length; i++) cells.at(i)];
  expect(dayCells, isNotEmpty);
  for (final cell in dayCells) {
    expect(tester.getSize(cell).width, moreOrLessEquals(48, epsilon: 0.01));
  }
}

Future<void> _startLesson(WidgetTester tester) async {
  await tester.tap(find.text('Iniciar clase'));
  await tester.pumpAndSettle();
  await _checkTargets(tester, 'pre-clase');
  await tester.tap(find.text('Comenzar clase'));
  // La clase en curso tiene un reloj: no se puede esperar a que "se asiente".
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await _checkTargets(tester, 'clase en curso');
}

Future<void> _finishLesson(WidgetTester tester) async {
  await tester.tap(find.text('Terminar clase'));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Terminar'));
  await tester.pumpAndSettle();
  await _checkTargets(tester, 'resumen de la clase');
  await tester.tap(find.text('Volver al inicio'));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in ControlSize.values) {
    testWidgets('objetivos táctiles del alumno con ${size.label}', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, heightDp: 2000, prefs: {'a11y.controlSize': size.name});
      await _openLogin(tester);
      await _login(tester, 'maikol');

      await tester.tap(find.text('Clases futuras'));
      await tester.pumpAndSettle();
      _expectCalendarCells(tester);
      await _checkTargets(tester, 'calendario de clases futuras');
      await _goBack(tester);

      await tester.tap(find.text('Historial de clases anteriores'));
      await tester.pumpAndSettle();
      await _checkTargets(tester, 'historial');
      await tester.tap(find.textContaining('comentarios').first);
      await tester.pumpAndSettle();
      await _checkTargets(tester, 'resumen desde el historial');
      await _goBack(tester);
      await _goBack(tester);

      await tester.tap(find.byTooltip('Avisos'));
      await tester.pumpAndSettle();
      await _checkTargets(tester, 'avisos');
      await _goBack(tester);

      await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
      await tester.pumpAndSettle();
      await _checkTargets(tester, 'ajustes');
      for (final menu in _settingsMenus) {
        await tester.tap(find.widgetWithText(SettingsMenuCard, menu));
        await tester.pumpAndSettle();
        await _checkTargets(tester, menu);
        await _goBack(tester);
      }
      semantics.dispose();
    });

    testWidgets('objetivos táctiles del profesor con ${size.label}', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpApp(
        tester,
        heightDp: 2000,
        prefs: {'a11y.controlSize': size.name},
      );
      await _openLogin(tester);
      await _login(tester, 'pepe');

      await tester.tap(find.text('Mis próximas clases'));
      await tester.pumpAndSettle();
      _expectCalendarCells(tester);
      await _checkTargets(tester, 'agenda');
      await _goBack(tester);

      // Clase en curso sin modo motricidad, con su resumen.
      await _startLesson(tester);
      await _finishLesson(tester);

      // Y otra clase con el modo motricidad activo.
      container.read(accessibilityProvider.notifier).setMotorMode(true);
      await tester.pumpAndSettle();
      await _startLesson(tester);
      await _finishLesson(tester);
      semantics.dispose();
    });
  }
}
