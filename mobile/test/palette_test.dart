import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/palette.dart';
import 'package:lsync/core/theme.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';

double contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lMax = l1 > l2 ? l1 : l2;
  final lMin = l1 > l2 ? l2 : l1;
  return (lMax + 0.05) / (lMin + 0.05);
}

void main() {
  group('LsPalette.of()', () {
    test('devuelve exactamente los colores esperados para cada ColorVision', () {
      expect(
        LsPalette.of(ColorVision.standard),
        const LsPalette(
          free: Color(0xFF2E7D32),
          booked: Color(0xFF1565C0),
          done: Color(0xFF6A1B9A),
          zoneUnvisited: Color(0xFF8E8E98),
          zoneLow: Color(0xFFF9A825),
          zoneMastered: Color(0xFF2E7D32),
          zoneFaults: Color(0xFFC62828),
        ),
      );

      expect(
        LsPalette.of(ColorVision.protanopia),
        const LsPalette(
          free: Color(0xFF0072B2),
          booked: Color(0xFFE69F00),
          done: Color(0xFF1A1A1A),
          zoneUnvisited: Color(0xFF8E8E98),
          zoneLow: Color(0xFFF0E442),
          zoneMastered: Color(0xFF003F7F),
          zoneFaults: Color(0xFFD55E00),
        ),
      );

      expect(
        LsPalette.of(ColorVision.deuteranopia),
        const LsPalette(
          free: Color(0xFF0072B2),
          booked: Color(0xFFE69F00),
          done: Color(0xFF882255),
          zoneUnvisited: Color(0xFF8E8E98),
          zoneLow: Color(0xFFF0E442),
          zoneMastered: Color(0xFF003F7F),
          zoneFaults: Color(0xFFD55E00),
        ),
      );

      expect(
        LsPalette.of(ColorVision.tritanopia),
        const LsPalette(
          free: Color(0xFF00897B),
          booked: Color(0xFFF4A582),
          done: Color(0xFF4A1486),
          zoneUnvisited: Color(0xFF8E8E98),
          zoneLow: Color(0xFFFDD0A2),
          zoneMastered: Color(0xFF00441B),
          zoneFaults: Color(0xFFD7301F),
        ),
      );

      expect(
        LsPalette.of(ColorVision.monochrome),
        const LsPalette(
          free: Color(0xFF1A1A1A),
          booked: Color(0xFF5E5E5E),
          done: Color(0xFFA3A3A3),
          zoneUnvisited: Color(0xFF8E8E98),
          zoneLow: Color(0xFFB0B0B0),
          zoneMastered: Color(0xFF5E5E5E),
          zoneFaults: Color(0xFF1A1A1A),
        ),
      );
    });
  });

  group('Contraste en paletas no estándar', () {
    final nonStandard = [
      ColorVision.protanopia,
      ColorVision.deuteranopia,
      ColorVision.tritanopia,
      ColorVision.monochrome,
    ];

    for (final vision in nonStandard) {
      test('paleta $vision tiene contraste >= 1.5 entre free/booked/done', () {
        final palette = LsPalette.of(vision);
        expect(contrast(palette.free, palette.booked), greaterThanOrEqualTo(1.5));
        expect(contrast(palette.free, palette.done), greaterThanOrEqualTo(1.5));
        expect(contrast(palette.booked, palette.done), greaterThanOrEqualTo(1.5));
      });

      test('paleta $vision tiene contraste >= 1.5 entre zoneLow/zoneMastered/zoneFaults', () {
        final palette = LsPalette.of(vision);
        expect(contrast(palette.zoneLow, palette.zoneMastered), greaterThanOrEqualTo(1.5));
        expect(contrast(palette.zoneLow, palette.zoneFaults), greaterThanOrEqualTo(1.5));
        expect(contrast(palette.zoneMastered, palette.zoneFaults), greaterThanOrEqualTo(1.5));
      });
    }
  });

  group('Integración con LsTokens y theme', () {
    test('buildTheme() con tritanopia asigna LsPalette.tritanopia', () {
      final theme = buildTheme(const AccessibilitySettings(colorVision: ColorVision.tritanopia));
      final tokens = theme.extension<LsTokens>()!;
      expect(tokens.palette, LsPalette.tritanopia);
    });

    test('alto contraste no cambia la paleta de color', () {
      final theme = buildTheme(
        const AccessibilitySettings(colorVision: ColorVision.protanopia, highContrast: true),
      );
      final tokens = theme.extension<LsTokens>()!;
      expect(tokens.palette, LsPalette.protanopia);
    });

    testWidgets('LsTokens.of(context).palette cambia al cambiar el tema', (tester) async {
      late LsPalette observedPalette;

      Widget buildWidget(ColorVision vision) => MaterialApp(
        key: ValueKey(vision),
        theme: buildTheme(AccessibilitySettings(colorVision: vision)),
        home: Builder(
          builder: (context) {
            observedPalette = LsTokens.of(context).palette;
            return const SizedBox();
          },
        ),
      );

      await tester.pumpWidget(buildWidget(ColorVision.standard));
      expect(observedPalette, LsPalette.standard);

      await tester.pumpWidget(buildWidget(ColorVision.deuteranopia));
      await tester.pumpAndSettle();
      expect(observedPalette, LsPalette.deuteranopia);

      await tester.pumpWidget(buildWidget(ColorVision.monochrome));
      await tester.pumpAndSettle();
      expect(observedPalette, LsPalette.monochrome);
    });
  });
}
