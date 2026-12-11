import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/buttons_settings_screen.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';

import 'helpers.dart';

Future<void> _openButtonsSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(SettingsMenuCard, 'Botones y motricidad'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'ButtonsSettingsScreen muestra su título en la AppBar, tres tamaños y el interruptor',
    (tester) async {
      await pumpApp(tester, heightDp: 1400);
      await signIn(tester, 'maikol');
      await _openButtonsSettings(tester);

      expect(find.widgetWithText(AppBar, 'Botones y motricidad'), findsOneWidget);
      expect(find.byType(ButtonsSettingsScreen), findsOneWidget);
      expect(
        find.widgetWithText(SettingsNote, 'Ningún botón baja de 48 dp, ni siquiera en compacto.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(
          SettingsNote,
          'En la clase, bajar el volumen anota una falta y subirlo, un comentario. '
          'También sirve un mando Bluetooth.',
        ),
        findsOneWidget,
      );
      for (final v in ControlSize.values) {
        expect(find.widgetWithText(RadioListTile<ControlSize>, v.label), findsOneWidget);
        expect(find.text(v.description), findsOneWidget);
      }
      expect(find.widgetWithText(SettingsSwitchTile, 'Modo motricidad'), findsOneWidget);
      expect(find.text('Dos botones gigantes, teclas de volumen, vibración y voz'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Botón de ejemplo'), findsOneWidget);
    },
  );

  testWidgets('tocar «Grandes» guarda a11y.controlSize y la vista previa pasa a medir 68 de alto', (
    tester,
  ) async {
    final container = await pumpApp(tester, heightDp: 1400);
    await signIn(tester, 'maikol');
    await _openButtonsSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    // Altura inicial (Normal = 54)
    final initialSize = tester.getSize(find.widgetWithText(FilledButton, 'Botón de ejemplo'));
    expect(initialSize.height, 54);

    // Cambiar a Grandes
    await tester.tap(find.widgetWithText(RadioListTile<ControlSize>, 'Grandes'));
    await tester.pumpAndSettle();

    expect(container.read(accessibilityProvider).controlSize, ControlSize.large);
    expect(prefs.getString('a11y.controlSize'), 'large');

    // Vista previa actualizada a 68 de alto
    final updatedSize = tester.getSize(find.widgetWithText(FilledButton, 'Botón de ejemplo'));
    expect(updatedSize.height, 68);
  });

  testWidgets('tocar el interruptor guarda a11y.motorMode = true', (tester) async {
    final container = await pumpApp(tester, heightDp: 1400);
    await signIn(tester, 'maikol');
    await _openButtonsSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);
    expect(container.read(accessibilityProvider).motorMode, isFalse);

    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Modo motricidad'));
    await tester.pumpAndSettle();

    expect(container.read(accessibilityProvider).motorMode, isTrue);
    expect(prefs.getBool('a11y.motorMode'), isTrue);
  });
}
