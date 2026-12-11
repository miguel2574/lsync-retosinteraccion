import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/app_background.dart';
import 'package:lsync/core/theme.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';

void main() {
  // ---------------------------------------------------------------------------
  // buildTheme() — tests unitarios
  // ---------------------------------------------------------------------------

  test('buildTheme() por defecto da card translúcida y plainBackground false', () {
    final theme = buildTheme();
    final tokens = theme.extension<LsTokens>()!;
    expect((tokens.card.a * 255.0).round(), lessThan(255)); // translúcido
    expect(tokens.plainBackground, isFalse);
  });

  test('solidGlass → tokens.card completamente opaca (alpha 255)', () {
    final theme = buildTheme(const AccessibilitySettings(solidGlass: true));
    final tokens = theme.extension<LsTokens>()!;
    expect((tokens.card.a * 255.0).round(), 255);
  });

  test(
    'highContrast → esquema highContrastLight, card opaca, plainBackground true y borde 2 dp',
    () {
      final theme = buildTheme(const AccessibilitySettings(highContrast: true));
      final tokens = theme.extension<LsTokens>()!;
      // Esquema highContrastLight: primary = negro por defecto
      expect(theme.colorScheme.primary, isNot(const Color(0xFF0B57D0)));
      expect((tokens.card.a * 255.0).round(), 255); // opaca
      expect(tokens.plainBackground, isTrue);
      // Borde de 2 dp en las tarjetas
      final cardBorder = (theme.cardTheme.shape as RoundedRectangleBorder).side;
      expect(cardBorder.width, 2.0);
    },
  );

  test('reduceMotion → splashFactory == NoSplash.splashFactory', () {
    final theme = buildTheme(const AccessibilitySettings(reduceMotion: true));
    expect(theme.splashFactory, NoSplash.splashFactory);
  });

  test('sin reduceMotion → splashFactory es el por defecto (no NoSplash)', () {
    final theme = buildTheme();
    expect(theme.splashFactory, isNot(NoSplash.splashFactory));
  });

  test('easyReading → bodyMedium.height == 1.5 y letterSpacing == 0.3', () {
    final theme = buildTheme(const AccessibilitySettings(easyReading: true));
    final body = theme.textTheme.bodyMedium!;
    expect(body.height, 1.5);
    expect(body.letterSpacing, 0.3);
  });

  test('easyReading → titulares sin letterSpacing negativo', () {
    final theme = buildTheme(const AccessibilitySettings(easyReading: true));
    expect(theme.textTheme.headlineMedium!.letterSpacing, greaterThanOrEqualTo(0));
    expect(theme.textTheme.headlineSmall!.letterSpacing, greaterThanOrEqualTo(0));
    expect(theme.textTheme.titleLarge!.letterSpacing, greaterThanOrEqualTo(0));
  });

  test('sin easyReading → bodyMedium.height no es 1.5', () {
    final theme = buildTheme();
    expect(theme.textTheme.bodyMedium!.height, isNot(1.5));
  });

  test('plainBackground → tokens.plainBackground true', () {
    final theme = buildTheme(const AccessibilitySettings(plainBackground: true));
    final tokens = theme.extension<LsTokens>()!;
    expect(tokens.plainBackground, isTrue);
  });

  test('controlSize por defecto da tokens 54 / 76 / 26', () {
    final theme = buildTheme();
    final tokens = theme.extension<LsTokens>()!;
    expect(tokens.controlHeight, 54);
    expect(tokens.primaryActionHeight, 76);
    expect(tokens.iconSize, 26);
  });

  test('controlSize compact da tokens 48 / 64 / 22', () {
    final theme = buildTheme(const AccessibilitySettings(controlSize: ControlSize.compact));
    final tokens = theme.extension<LsTokens>()!;
    expect(tokens.controlHeight, 48);
    expect(tokens.primaryActionHeight, 64);
    expect(tokens.iconSize, 22);
  });

  test('controlSize large da tokens 68 / 96 / 36', () {
    final theme = buildTheme(const AccessibilitySettings(controlSize: ControlSize.large));
    final tokens = theme.extension<LsTokens>()!;
    expect(tokens.controlHeight, 68);
    expect(tokens.primaryActionHeight, 96);
    expect(tokens.iconSize, 36);
  });

  test('con compact, FilledButton del tema tiene alto 48 (nunca menos)', () {
    final theme = buildTheme(const AccessibilitySettings(controlSize: ControlSize.compact));
    final minSize = theme.filledButtonTheme.style?.minimumSize?.resolve({});
    expect(minSize?.height, 48);
    expect(minSize?.height, greaterThanOrEqualTo(48));
  });

  test('buildTheme() por defecto no cambia los tests existentes (card translúcida)', () {
    final theme = buildTheme();
    final tokens = theme.extension<LsTokens>()!;
    // El color base translúcido del cristal
    expect(tokens.card, const Color(0xADFFFFFF));
  });

  // ---------------------------------------------------------------------------
  // AppBackdrop — widget tests
  // ---------------------------------------------------------------------------

  testWidgets('sin plainBackground, AppBackdrop contiene CustomPaint con RoadArtPainter', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const AppBackdrop(child: SizedBox.expand()),
      ),
    );
    // Debe encontrar al menos un CustomPaint cuyo painter es RoadArtPainter
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<RoadArtPainter>()
        .toList();
    expect(painters, isNotEmpty);
  });

  testWidgets(
    'con plainBackground, AppBackdrop NO contiene ningún CustomPaint con RoadArtPainter',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(const AccessibilitySettings(plainBackground: true)),
          home: const AppBackdrop(child: SizedBox.expand()),
        ),
      );
      final painters = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<RoadArtPainter>()
          .toList();
      expect(painters, isEmpty);
    },
  );

  testWidgets('con highContrast, AppBackdrop NO contiene RoadArtPainter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(const AccessibilitySettings(highContrast: true)),
        home: const AppBackdrop(child: SizedBox.expand()),
      ),
    );
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<RoadArtPainter>()
        .toList();
    expect(painters, isEmpty);
  });
}
