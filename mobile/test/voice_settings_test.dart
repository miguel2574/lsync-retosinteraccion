import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';
import 'package:lsync/features/accessibility/voice_settings_screen.dart';

import 'helpers.dart';

Future<void> _openVoiceSettings(WidgetTester tester) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute(builder: (_) => const VoiceSettingsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('por defecto el interruptor está activado; al tocarlo pasa a false y se guarda', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');
    await _openVoiceSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    expect(find.widgetWithText(AppBar, 'Voz'), findsOneWidget);
    expect(
      find.widgetWithText(
        SettingsNote,
        'En la clase, las faltas y los comentarios se confirman en voz alta.',
      ),
      findsOneWidget,
    );

    final switchFinder = find.widgetWithText(SettingsSwitchTile, 'Respuestas habladas');
    expect(switchFinder, findsOneWidget);

    var tile = tester.widget<SettingsSwitchTile>(switchFinder);
    expect(tile.value, isTrue);
    expect(container.read(accessibilityProvider).spokenReplies, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    tile = tester.widget<SettingsSwitchTile>(switchFinder);
    expect(tile.value, isFalse);
    expect(container.read(accessibilityProvider).spokenReplies, isFalse);
    expect(prefs.getBool('a11y.spokenReplies'), isFalse);
  });

  testWidgets('refleja el estado inicial cuando está desactivado y permite activarlo', (
    tester,
  ) async {
    final container = await pumpApp(tester, prefs: {'a11y.spokenReplies': false});
    await signIn(tester, 'maikol');
    await _openVoiceSettings(tester);

    final prefs = container.read(sharedPreferencesProvider);

    final switchFinder = find.widgetWithText(SettingsSwitchTile, 'Respuestas habladas');
    var tile = tester.widget<SettingsSwitchTile>(switchFinder);
    expect(tile.value, isFalse);
    expect(container.read(accessibilityProvider).spokenReplies, isFalse);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    tile = tester.widget<SettingsSwitchTile>(switchFinder);
    expect(tile.value, isTrue);
    expect(container.read(accessibilityProvider).spokenReplies, isTrue);
    expect(prefs.getBool('a11y.spokenReplies'), isTrue);
  });
}
