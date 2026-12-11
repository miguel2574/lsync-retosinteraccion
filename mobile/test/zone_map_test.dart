import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/map.dart';
import 'package:lsync/core/palette.dart';
import 'package:lsync/core/patterns.dart';
import 'package:lsync/core/theme.dart';
import 'package:lsync/demo/demo_progress.dart';
import 'package:lsync/features/progress/models.dart';
import 'package:lsync/features/progress/zone_geo.dart';
import 'package:lsync/features/progress/zone_map.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Envuelve un widget con un tema y ProviderScope mínimos para tests.
Widget _wrap(Widget child, {LsPalette? palette, Color? hairline}) {
  final tokens = LsTokens(
    palette: palette ?? LsPalette.standard,
    hairline: hairline ?? const Color(0xFFE4E4E9),
  );
  return ProviderScope(
    overrides: [mapTileUrlProvider.overrideWithValue(null)],
    child: MaterialApp(
      themeAnimationDuration: Duration.zero,
      theme: ThemeData(useMaterial3: true, extensions: [tokens]),
      home: Scaffold(body: child),
    ),
  );
}

/// Monta el mapa en un lienzo de 400×420 y deja que se aplique el encuadre.
Future<void> _pumpMap(
  WidgetTester tester,
  Widget child, {
  LsPalette? palette,
  Color? hairline,
}) async {
  tester.view.physicalSize = const Size(400, 420);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrap(child, palette: palette, hairline: hairline));
  await tester.pump();
  await tester.pump();
}

/// El `CustomPaint` de las zonas es el único que declara semántica propia.
CustomPainter _zonePainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: find.byType(ZoneMap), matching: find.byType(CustomPaint)),
    )
    .map((paint) => paint.painter)
    .whereType<CustomPainter>()
    .firstWhere((painter) => painter.semanticsBuilder != null);

/// Zonas mínimas para el test de un toque fuera de los hexágonos.
const _simpleZones = <Zone>[
  Zone(id: 'centro', name: 'Centro', q: 0, r: 0, classes: 5, faults: 1),
  Zone(id: 'barrio-alto', name: 'Barrio Alto', q: -1, r: -1, classes: 3, faults: 6),
];

void main() {
  // -------------------------------------------------------------------------
  // ZoneLevelStyle extension
  // -------------------------------------------------------------------------

  group('ZoneLevelStyle', () {
    test('cada nivel tiene un pattern distinto o null', () {
      expect(ZoneLevel.unvisited.pattern, isNull);
      expect(ZoneLevel.low.pattern, FillPattern.dots);
      expect(ZoneLevel.mastered.pattern, FillPattern.solid);
      expect(ZoneLevel.faults.pattern, FillPattern.crosshatch);
      // Todos distintos
      final patterns = [
        ZoneLevel.unvisited.pattern,
        ZoneLevel.low.pattern,
        ZoneLevel.mastered.pattern,
        ZoneLevel.faults.pattern,
      ];
      final set = patterns.toSet();
      expect(set.length, 4);
    });

    test('cada nivel tiene un icon distinto', () {
      final icons = ZoneLevel.values.map((l) => l.icon).toSet();
      expect(icons.length, ZoneLevel.values.length);
    });

    test('colorIn devuelve colores de la paleta estándar', () {
      const p = LsPalette.standard;
      expect(ZoneLevel.unvisited.colorIn(p), p.zoneUnvisited);
      expect(ZoneLevel.low.colorIn(p), p.zoneLow);
      expect(ZoneLevel.mastered.colorIn(p), p.zoneMastered);
      expect(ZoneLevel.faults.colorIn(p), p.zoneFaults);
    });
  });

  // -------------------------------------------------------------------------
  // ZoneMap — montaje
  // -------------------------------------------------------------------------

  group('ZoneMap montaje', () {
    testWidgets('se monta con zonas de demo sin errores', (tester) async {
      await _pumpMap(tester, ZoneMap(zones: demoZones, routes: demoRoutes, onZoneTap: (_) {}));
      expect(tester.takeException(), isNull);
      expect(find.byType(ZoneMap), findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
    });

    testWidgets('se monta con las cinco paletas sin errores', (tester) async {
      const palettes = [
        LsPalette.standard,
        LsPalette.protanopia,
        LsPalette.deuteranopia,
        LsPalette.tritanopia,
        LsPalette.monochrome,
      ];

      for (var i = 0; i < palettes.length; i++) {
        await _pumpMap(
          tester,
          ZoneMap(zones: demoZones, routes: demoRoutes, onZoneTap: (_) {}),
          palette: palettes[i],
        );
        expect(tester.takeException(), isNull, reason: 'paleta $i');
      }
    });

    testWidgets('se monta con lista vacía sin errores', (tester) async {
      await _pumpMap(tester, ZoneMap(zones: const [], routes: const [], onZoneTap: (_) {}));
      expect(tester.takeException(), isNull);
    });
  });

  group('ZoneMap repintado', () {
    testWidgets('repinta si cambia el nivel resaltado', (tester) async {
      Widget map(ZoneLevel? highlight) =>
          ZoneMap(zones: demoZones, routes: demoRoutes, onZoneTap: (_) {}, highlight: highlight);

      await _pumpMap(tester, map(null));
      final before = _zonePainter(tester);
      await _pumpMap(tester, map(ZoneLevel.faults));
      final after = _zonePainter(tester);

      expect(after.shouldRepaint(before), isTrue);
    });
  });

  // -------------------------------------------------------------------------
  // ZoneMap — toque en zona
  // -------------------------------------------------------------------------

  group('ZoneMap toque', () {
    testWidgets('tocar el centro de Barrio Alto llama a onZoneTap', (tester) async {
      Zone? tapped;
      await _pumpMap(
        tester,
        ZoneMap(zones: demoZones, routes: const [], onZoneTap: (z) => tapped = z),
      );

      final layer = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter?.semanticsBuilder != null,
      );
      final camera = MapCamera.of(tester.element(layer));
      final topLeft = tester.getTopLeft(find.byType(ZoneMap));
      final center = camera.latLngToScreenOffset(zoneCenterLatLng(-1, -1));

      await tester.tapAt(topLeft + center);
      // flutter_map retrasa el toque para distinguirlo del doble toque.
      await tester.pump(const Duration(milliseconds: 300));

      expect(tapped, isNotNull);
      expect(tapped!.id, 'barrio-alto');
    });

    testWidgets('tocar fuera de los hexágonos no llama a onZoneTap', (tester) async {
      var tapCount = 0;
      await _pumpMap(
        tester,
        ZoneMap(zones: _simpleZones, routes: const [], onZoneTap: (_) => tapCount++),
      );

      // Esquina superior izquierda del mapa: con el margen del encuadre, queda fuera.
      final topLeft = tester.getTopLeft(find.byType(ZoneMap));
      await tester.tapAt(topLeft + const Offset(2, 2));
      await tester.pump(const Duration(milliseconds: 300));

      expect(tapCount, 0);
    });
  });

  // -------------------------------------------------------------------------
  // ZoneMap — semántica (TalkBack)
  // -------------------------------------------------------------------------

  group('ZoneMap semántica', () {
    testWidgets('hay un nodo semántico por zona de demo', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpMap(tester, ZoneMap(zones: demoZones, routes: const [], onZoneTap: (_) {}));

      for (final zone in demoZones) {
        final label = RegExp('^${RegExp.escape(zone.name)}:');
        expect(find.semantics.byLabel(label), findsOneWidget, reason: zone.id);
      }

      handle.dispose();
    });

    testWidgets('tocar el nodo semántico de El Pilar llama a onZoneTap', (tester) async {
      final handle = tester.ensureSemantics();
      Zone? tapped;

      await _pumpMap(
        tester,
        ZoneMap(zones: demoZones, routes: const [], onZoneTap: (z) => tapped = z),
      );

      // El Pilar (barrio-alto) tiene 3 clases y 6 faltas → ZoneLevel.faults → "Muchas faltas"
      final node = find.semantics.byLabel(RegExp('^El Pilar: Muchas faltas'));
      expect(node, findsOneWidget);

      tester.semantics.tap(node);
      await tester.pump();

      expect(tapped, isNotNull);
      expect(tapped!.id, 'barrio-alto');

      handle.dispose();
    });
  });

  // -------------------------------------------------------------------------
  // ZoneMap — recorridos y botón Centrar
  // -------------------------------------------------------------------------

  group('ZoneMap capas', () {
    testWidgets('con showRoutes hay una capa de polilíneas y sin él no', (tester) async {
      await _pumpMap(tester, ZoneMap(zones: demoZones, routes: demoRoutes, onZoneTap: (_) {}));
      expect(find.byWidgetPredicate((widget) => widget is PolylineLayer<Object>), findsOneWidget);

      await _pumpMap(
        tester,
        ZoneMap(zones: demoZones, routes: demoRoutes, onZoneTap: (_) {}, showRoutes: false),
      );
      expect(find.byWidgetPredicate((widget) => widget is PolylineLayer<Object>), findsNothing);
    });

    testWidgets('el botón Centrar el mapa existe y vuelve a encuadrar', (tester) async {
      await _pumpMap(tester, ZoneMap(zones: demoZones, routes: const [], onZoneTap: (_) {}));

      final button = find.byTooltip('Centrar el mapa');
      expect(button, findsOneWidget);

      await tester.tap(button);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  // -------------------------------------------------------------------------
  // ZoneLegend
  // -------------------------------------------------------------------------

  group('ZoneLegend', () {
    testWidgets('muestra los cuatro niveles', (tester) async {
      await _pumpMap(tester, const ZoneLegend());
      for (final level in ZoneLevel.values) {
        expect(find.textContaining(level.label), findsAtLeastNWidgets(1));
      }
    });

    testWidgets('muestra «Dominada (5)» cuando counts lo indica', (tester) async {
      await _pumpMap(
        tester,
        ZoneLegend(
          counts: {
            ZoneLevel.mastered: 5,
            ZoneLevel.faults: 3,
            ZoneLevel.low: 6,
            ZoneLevel.unvisited: 5,
          },
        ),
      );
      expect(find.text('Dominada (5)'), findsOneWidget);
    });

    testWidgets('la leyenda se monta con paleta monochrome sin errores', (tester) async {
      await _pumpMap(tester, const ZoneLegend(), palette: LsPalette.monochrome);
      expect(tester.takeException(), isNull);
    });
  });

  group('sin depender del color', () {
    test('cada nivel tiene su trama, su borde y su icono, todos distintos', () {
      const levels = ZoneLevel.values;
      expect({for (final l in levels) l.pattern}.length, levels.length);
      expect({for (final l in levels) l.border}.length, levels.length);
      expect({for (final l in levels) l.icon}.length, levels.length);
    });

    testWidgets('la leyenda con onSelected marca el nivel elegido', (tester) async {
      ZoneLevel? chosen = ZoneLevel.low;
      await _pumpMap(
        tester,
        ZoneLegend(selected: ZoneLevel.low, onSelected: (level) => chosen = level),
      );
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Poca práctica')),
        matchesSemantics(
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          label: 'Poca práctica',
          hint: 'Ver todas las zonas',
        ),
      );
      await tester.tap(find.text('Poca práctica'));
      expect(chosen, isNull);
      await tester.tap(find.text('Dominada'));
      expect(chosen, ZoneLevel.mastered);
      handle.dispose();
    });
  });
}
