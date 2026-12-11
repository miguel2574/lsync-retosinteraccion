import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/display_settings_screen.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';

import 'helpers.dart';

Future<void> _openDisplaySettings(WidgetTester tester) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute(builder: (_) => const DisplaySettingsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cada interruptor cambia su campo en accessibilityProvider y se guarda', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    await _openDisplaySettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    // Reducir animaciones
    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Reducir animaciones'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).reduceMotion, isTrue);
    expect(prefs.getBool('a11y.reduceMotion'), isTrue);

    // Cristal sólido
    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Cristal sólido'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).solidGlass, isTrue);
    expect(prefs.getBool('a11y.solidGlass'), isTrue);

    // Fondo liso
    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Fondo liso'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).plainBackground, isTrue);
    expect(prefs.getBool('a11y.plainBackground'), isTrue);

    // Alto contraste
    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Alto contraste'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).highContrast, isTrue);
    expect(prefs.getBool('a11y.highContrast'), isTrue);
  });

  testWidgets(
    'con alto contraste, cristal y fondo están deshabilitados, activados y muestran nota',
    (tester) async {
      final container = await pumpApp(
        tester,
        prefs: {'a11y.solidGlass': false, 'a11y.plainBackground': false},
      );
      await signIn(tester, 'maikol');
      await _openDisplaySettings(tester);

      // Activar alto contraste
      await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Alto contraste'));
      await tester.pumpAndSettle();

      expect(find.text('Incluido en alto contraste'), findsNWidgets(2));

      final solidTile = tester.widget<SettingsSwitchTile>(
        find.widgetWithText(SettingsSwitchTile, 'Cristal sólido'),
      );
      expect(solidTile.value, isTrue);
      expect(solidTile.onChanged, isNull);
      expect(solidTile.subtitle, 'Incluido en alto contraste');

      final plainTile = tester.widget<SettingsSwitchTile>(
        find.widgetWithText(SettingsSwitchTile, 'Fondo liso'),
      );
      expect(plainTile.value, isTrue);
      expect(plainTile.onChanged, isNull);
      expect(plainTile.subtitle, 'Incluido en alto contraste');

      // Los valores reales guardados no han cambiado
      expect(container.read(accessibilityProvider).solidGlass, isFalse);
      expect(container.read(accessibilityProvider).plainBackground, isFalse);

      // Desactivar alto contraste restaura los interruptores
      await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Alto contraste'));
      await tester.pumpAndSettle();

      final restoredSolidTile = tester.widget<SettingsSwitchTile>(
        find.widgetWithText(SettingsSwitchTile, 'Cristal sólido'),
      );
      expect(restoredSolidTile.value, isFalse);
      expect(restoredSolidTile.onChanged, isNotNull);
      expect(restoredSolidTile.subtitle, 'Tarjetas opacas, sin transparencias');

      final restoredPlainTile = tester.widget<SettingsSwitchTile>(
        find.widgetWithText(SettingsSwitchTile, 'Fondo liso'),
      );
      expect(restoredPlainTile.value, isFalse);
      expect(restoredPlainTile.onChanged, isNotNull);
      expect(restoredPlainTile.subtitle, 'Sin la ilustración de carreteras');
    },
  );

  testWidgets('refleja las preferencias guardadas al arrancar', (tester) async {
    await pumpApp(
      tester,
      prefs: {
        'a11y.highContrast': true,
        'a11y.reduceMotion': true,
        'a11y.solidGlass': false,
        'a11y.plainBackground': false,
      },
    );
    await signIn(tester, 'maikol');
    await _openDisplaySettings(tester);

    final highContrastTile = tester.widget<SettingsSwitchTile>(
      find.widgetWithText(SettingsSwitchTile, 'Alto contraste'),
    );
    expect(highContrastTile.value, isTrue);

    final reduceMotionTile = tester.widget<SettingsSwitchTile>(
      find.widgetWithText(SettingsSwitchTile, 'Reducir animaciones'),
    );
    expect(reduceMotionTile.value, isTrue);

    final solidTile = tester.widget<SettingsSwitchTile>(
      find.widgetWithText(SettingsSwitchTile, 'Cristal sólido'),
    );
    expect(solidTile.value, isTrue);
    expect(solidTile.onChanged, isNull);
    expect(solidTile.subtitle, 'Incluido en alto contraste');
  });

  testWidgets('no produce desbordamientos con texto muy grande', (tester) async {
    final container = await pumpApp(tester, prefs: {'a11y.textSize': 'extraLarge'});
    await signIn(tester, 'maikol');
    await _openDisplaySettings(tester);

    expect(tester.takeException(), isNull);
    expect(container.read(accessibilityProvider).textSize, TextSize.extraLarge);
  });
}
