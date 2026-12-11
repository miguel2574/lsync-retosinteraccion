import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';

import 'helpers.dart';

Finder get _home => find.text('Hola, Maikol');

void main() {
  testWidgets('el tamaño de texto se aplica al inicio', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');

    container.read(accessibilityProvider.notifier).setTextSize(TextSize.large);
    await tester.pumpAndSettle();

    final context = tester.element(_home);
    expect(MediaQuery.textScalerOf(context).scale(1), 1.2);
  });

  testWidgets('negrita y reducir animaciones se aplican al inicio', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');

    final controller = container.read(accessibilityProvider.notifier);
    controller.setBoldText(true);
    controller.setReduceMotion(true);
    await tester.pumpAndSettle();

    final context = tester.element(_home);
    expect(MediaQuery.boldTextOf(context), isTrue);
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
  });

  testWidgets('el alto contraste cambia el colorScheme', (tester) async {
    final container = await pumpApp(tester);
    await signIn(tester, 'maikol');

    container.read(accessibilityProvider.notifier).setHighContrast(true);
    await tester.pumpAndSettle();

    final context = tester.element(_home);
    expect(Theme.of(context).colorScheme, const ColorScheme.highContrastLight());
  });

  testWidgets('las preferencias guardadas se aplican al arrancar', (tester) async {
    await pumpApp(tester, prefs: {'a11y.textSize': 'extraLarge'});
    await signIn(tester, 'maikol');

    final context = tester.element(_home);
    expect(MediaQuery.textScalerOf(context).scale(1), 1.4);
  });
}
