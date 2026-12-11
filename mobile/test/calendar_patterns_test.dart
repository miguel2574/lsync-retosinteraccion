import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lsync/core/dates.dart';
import 'package:lsync/core/palette.dart';
import 'package:lsync/core/patterns.dart';
import 'package:lsync/core/theme.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/bookings/day_status.dart';
import 'package:lsync/features/bookings/month_calendar.dart';

Widget _host(
  Widget content, {
  AccessibilitySettings settings = const AccessibilitySettings(),
  TextScaler textScaler = TextScaler.noScaling,
}) => MaterialApp(
  theme: buildTheme(settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: textScaler),
    child: child!,
  ),
  home: Scaffold(body: content),
);

Widget _calendar(DayStatus? Function(DateTime day) statusOf) => Padding(
  padding: const EdgeInsets.all(8),
  child: MonthCalendar(
    month: DateTime(2026, 11),
    selected: DateTime(2026, 11, 11),
    statusOf: statusOf,
    onSelect: (_) {},
    onMonthChanged: (_) {},
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  group('cada estado se distingue sin color', () {
    test('trama distinta para cada estado', () {
      expect({for (final s in DayStatus.values) s.pattern}.length, DayStatus.values.length);
    });

    test('icono distinto para cada estado', () {
      expect({for (final s in DayStatus.values) s.icon}.length, DayStatus.values.length);
    });

    test('el color sale de la paleta recibida', () {
      expect(DayStatus.booked.colorIn(LsPalette.deuteranopia), LsPalette.deuteranopia.booked);
      expect(DayStatus.done.colorIn(LsPalette.protanopia), LsPalette.protanopia.done);
    });
  });

  group('leyenda', () {
    testWidgets('muestra una trama coloreada con la paleta de deuteranopia', (tester) async {
      await tester.pumpWidget(
        _host(
          const CalendarLegend(),
          settings: const AccessibilitySettings(colorVision: ColorVision.deuteranopia),
        ),
      );

      final boxes = tester.widgetList<PatternBox>(find.byType(PatternBox));
      expect(boxes, hasLength(DayStatus.values.length));
      expect(boxes.any((b) => b.color == LsPalette.deuteranopia.booked), isTrue);
    });
  });

  group('calendario', () {
    testWidgets('un día reservado muestra el icono de evento', (tester) async {
      await tester.pumpWidget(_host(_calendar((day) => day.day == 11 ? DayStatus.booked : null)));

      expect(find.byIcon(Icons.event), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets(
      'un día con estado muestra el número sobre una pastilla sólida con el color del estado',
      (tester) async {
        await tester.pumpWidget(_host(_calendar((day) => day.day == 11 ? DayStatus.done : null)));

        final dayText = find.text('11');
        expect(dayText, findsOneWidget);

        final decoratedBoxFinder = find.ancestor(of: dayText, matching: find.byType(DecoratedBox));
        expect(decoratedBoxFinder, findsWidgets);

        final matchingBox = tester
            .widgetList<DecoratedBox>(decoratedBoxFinder)
            .firstWhere(
              (box) =>
                  box.decoration is BoxDecoration &&
                  (box.decoration as BoxDecoration).color == LsPalette.standard.done,
            );
        final decoration = matchingBox.decoration as BoxDecoration;
        expect(decoration.borderRadius, BorderRadius.circular(8));
      },
    );

    testWidgets('con texto muy grande se monta sin overflow', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _host(
          _calendar(
            (day) => switch (day.day % 3) {
              0 => DayStatus.done,
              1 => DayStatus.booked,
              _ => DayStatus.free,
            },
          ),
          textScaler: const TextScaler.linear(1.4),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MonthCalendar), findsOneWidget);
    });

    testWidgets('con el valor por defecto, el Semantics de cada día mide al menos 48 de alto', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _calendar(
            (day) => switch (day.day % 3) {
              0 => DayStatus.done,
              1 => DayStatus.booked,
              _ => null,
            },
          ),
        ),
      );

      for (var d = 1; d <= 30; d++) {
        final day = DateTime(2026, 11, d);
        final finder = find.bySemanticsLabel(RegExp('^${formatDay(day)}'));
        expect(finder, findsOneWidget);
        expect(tester.getSize(finder).height, greaterThanOrEqualTo(48.0));
      }
    });

    testWidgets('con ControlSize.large, el Semantics de cada día mide 68 de alto', (tester) async {
      await tester.pumpWidget(
        _host(
          _calendar(
            (day) => switch (day.day % 3) {
              0 => DayStatus.done,
              1 => DayStatus.booked,
              _ => null,
            },
          ),
          settings: const AccessibilitySettings(controlSize: ControlSize.large),
        ),
      );

      for (var d = 1; d <= 30; d++) {
        final day = DateTime(2026, 11, d);
        final finder = find.bySemanticsLabel(RegExp('^${formatDay(day)}'));
        expect(finder, findsOneWidget);
        expect(tester.getSize(finder).height, 68.0);
      }
    });
  });
}
