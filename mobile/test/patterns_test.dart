import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/patterns.dart';

void main() {
  // ---------------------------------------------------------------------------
  // foregroundOn() — contraste WCAG
  // ---------------------------------------------------------------------------

  test('foregroundOn() sobre azul oscuro devuelve blanco', () {
    expect(foregroundOn(const Color(0xFF1565C0)), Colors.white);
  });

  test('foregroundOn() sobre amarillo claro devuelve negro', () {
    expect(foregroundOn(const Color(0xFFF0E442)), Colors.black);
  });

  // ---------------------------------------------------------------------------
  // PatternBox — tramas dibujadas
  // ---------------------------------------------------------------------------

  Widget host(FillPattern pattern) => Center(
    child: PatternBox(color: const Color(0xFF1565C0), pattern: pattern, size: const Size(80, 40)),
  );

  testWidgets('solid rellena el rrect y no pinta líneas ni círculos', (tester) async {
    await tester.pumpWidget(host(FillPattern.solid));

    expect(find.byType(PatternBox), paints..rrect(color: const Color(0xFF1565C0)));
    expect(find.byType(PatternBox), paintsExactlyCountTimes(#drawLine, 0));
    expect(find.byType(PatternBox), paintsExactlyCountTimes(#drawCircle, 0));
  });

  testWidgets('stripes pinta líneas y ningún círculo', (tester) async {
    await tester.pumpWidget(host(FillPattern.stripes));

    expect(
      find.byType(PatternBox),
      paints
        ..rrect()
        ..line(),
    );
    expect(find.byType(PatternBox), paintsExactlyCountTimes(#drawCircle, 0));
  });

  testWidgets('crosshatch pinta líneas y ningún círculo', (tester) async {
    await tester.pumpWidget(host(FillPattern.crosshatch));

    expect(
      find.byType(PatternBox),
      paints
        ..rrect()
        ..line(),
    );
    expect(find.byType(PatternBox), paintsExactlyCountTimes(#drawCircle, 0));
  });

  testWidgets('dots pinta círculos y ninguna línea', (tester) async {
    await tester.pumpWidget(host(FillPattern.dots));

    expect(
      find.byType(PatternBox),
      paints
        ..rrect()
        ..circle(),
    );
    expect(find.byType(PatternBox), paintsExactlyCountTimes(#drawLine, 0));
  });
}
