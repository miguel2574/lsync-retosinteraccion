import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';
import 'package:lsync/features/accessibility/text_settings_screen.dart';

import 'helpers.dart';

Future<void> _openTextSettings(WidgetTester tester) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute(builder: (_) => const TextSettingsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('elegir «Grande» deja TextSize.large y guarda a11y.textSize', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    await _openTextSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    await tester.tap(find.widgetWithText(RadioListTile<TextSize>, 'Grande'));
    await tester.pumpAndSettle();

    expect(container.read(accessibilityProvider).textSize, TextSize.large);
    expect(prefs.getString('a11y.textSize'), 'large');
  });

  testWidgets('los dos interruptores cambian boldText y easyReading y los guardan', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    await _openTextSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Texto en negrita'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).boldText, isTrue);
    expect(prefs.getBool('a11y.boldText'), isTrue);

    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Lectura fácil'));
    await tester.pumpAndSettle();
    expect(container.read(accessibilityProvider).easyReading, isTrue);
    expect(prefs.getBool('a11y.easyReading'), isTrue);
  });

  testWidgets('refleja el estado inicial guardado (negrita activada)', (tester) async {
    await pumpApp(tester, prefs: {'a11y.boldText': true});
    await signIn(tester, 'maikol');
    await _openTextSettings(tester);

    final boldTile = tester.widget<SettingsSwitchTile>(
      find.widgetWithText(SettingsSwitchTile, 'Texto en negrita'),
    );
    expect(boldTile.value, isTrue);

    final easyReadingTile = tester.widget<SettingsSwitchTile>(
      find.widgetWithText(SettingsSwitchTile, 'Lectura fácil'),
    );
    expect(easyReadingTile.value, isFalse);
  });

  testWidgets('no produce desbordamientos con «Muy grande»', (tester) async {
    final container = await pumpApp(tester, prefs: {'a11y.textSize': 'extraLarge'});
    await signIn(tester, 'maikol');
    await _openTextSettings(tester);

    expect(tester.takeException(), isNull);
    expect(container.read(accessibilityProvider).textSize, TextSize.extraLarge);
  });
}
