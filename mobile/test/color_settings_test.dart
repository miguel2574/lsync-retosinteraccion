import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/palette.dart';
import 'package:lsync/core/patterns.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/color_settings_screen.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';
import 'package:lsync/features/bookings/month_calendar.dart';

import 'helpers.dart';

Future<void> _openColorSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(SettingsMenuCard, 'Color'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ColorSettingsScreen muestra su título en la AppBar, opciones y nota', (
    tester,
  ) async {
    await pumpApp(tester, heightDp: 1400);
    await signIn(tester, 'maikol');
    await _openColorSettings(tester);

    expect(find.widgetWithText(AppBar, 'Color'), findsOneWidget);
    expect(find.byType(ColorSettingsScreen), findsOneWidget);
    expect(
      find.widgetWithText(
        SettingsNote,
        'Las rayas, los puntos y los iconos se ven siempre, con cualquier paleta.',
      ),
      findsOneWidget,
    );
    for (final v in ColorVision.values) {
      expect(find.widgetWithText(RadioListTile<ColorVision>, v.label), findsOneWidget);
      expect(find.text(v.description), findsOneWidget);
    }
  });

  testWidgets('tocar «Tritanopia» guarda a11y.colorVision y actualiza la vista previa al momento', (
    tester,
  ) async {
    final container = await pumpApp(tester, heightDp: 1400);
    await signIn(tester, 'maikol');
    await _openColorSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    // Vista previa inicial con paleta estándar
    expect(find.byType(CalendarLegend), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is PatternBox && w.color == LsPalette.standard.free),
      findsOneWidget,
    );

    // Cambiar a Tritanopia
    await tester.tap(find.widgetWithText(RadioListTile<ColorVision>, 'Tritanopia'));
    await tester.pumpAndSettle();

    expect(container.read(accessibilityProvider).colorVision, ColorVision.tritanopia);
    expect(prefs.getString('a11y.colorVision'), 'tritanopia');

    // Vista previa actualizada al momento con la paleta tritanopia
    expect(
      find.byWidgetPredicate((w) => w is PatternBox && w.color == LsPalette.tritanopia.free),
      findsOneWidget,
    );
  });
}
