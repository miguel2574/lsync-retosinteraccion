import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../core/map.dart';
import '../../core/palette.dart';
import '../../core/patterns.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'models.dart';
import 'zone_geo.dart';

// ---------------------------------------------------------------------------
// ZoneLevelStyle extension
// ---------------------------------------------------------------------------

/// Tipo de borde de una zona: la tercera pista, junto a la trama y el icono, para
/// distinguir los niveles sin depender del color.
enum ZoneBorder { dotted, dashed, solid, double }

/// Estilo visual de cada nivel de zona: trama, borde, icono y color de paleta.
extension ZoneLevelStyle on ZoneLevel {
  /// Trama de relleno. `unvisited` → null (sin relleno).
  FillPattern? get pattern => switch (this) {
    ZoneLevel.unvisited => null,
    ZoneLevel.low => FillPattern.dots,
    ZoneLevel.mastered => FillPattern.solid,
    ZoneLevel.faults => FillPattern.crosshatch,
  };

  /// Borde de la zona: punteado, discontinuo, continuo o doble.
  ZoneBorder get border => switch (this) {
    ZoneLevel.unvisited => ZoneBorder.dotted,
    ZoneLevel.low => ZoneBorder.dashed,
    ZoneLevel.mastered => ZoneBorder.solid,
    ZoneLevel.faults => ZoneBorder.double,
  };

  /// Icono representativo del nivel.
  IconData get icon => switch (this) {
    ZoneLevel.unvisited => Icons.help_outline,
    ZoneLevel.low => Icons.trending_up,
    ZoneLevel.mastered => Icons.check,
    ZoneLevel.faults => Icons.warning_amber,
  };

  /// Color del nivel en la paleta dada.
  Color colorIn(LsPalette p) => switch (this) {
    ZoneLevel.unvisited => p.zoneUnvisited,
    ZoneLevel.low => p.zoneLow,
    ZoneLevel.mastered => p.zoneMastered,
    ZoneLevel.faults => p.zoneFaults,
  };
}

/// Pinta una zona (o la muestra de la leyenda) con las tres pistas de su nivel: tinte y trama,
/// borde propio y, si [faded], solo un contorno gris para dejar ver las zonas resaltadas.
void paintZoneShape(
  Canvas canvas,
  Path path,
  ZoneLevel level,
  LsPalette palette, {
  bool faded = false,
}) {
  final color = level.colorIn(palette);
  if (faded) {
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.zoneUnvisited.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    return;
  }

  final pattern = level.pattern;
  if (pattern != null) {
    // Tinte suave (se ve el mapa) y trama marcada en un tono oscuro del color de la zona:
    // son líneas finas, así que tapan poco y se distinguen también en escala de grises.
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.18));
    paintPattern(canvas, path, pattern, inkOf(color).withValues(alpha: 0.7), gap: 10);
  }

  Paint stroke(double width, Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  switch (level.border) {
    case ZoneBorder.dotted:
      _drawDashed(canvas, path, stroke(2, color), dash: 1, gap: 6);
    case ZoneBorder.dashed:
      _drawDashed(canvas, path, stroke(3, color), dash: 12, gap: 7);
    case ZoneBorder.solid:
      canvas.drawPath(path, stroke(3, color));
    case ZoneBorder.double:
      // Dos líneas: una gruesa y una blanca fina por el centro.
      canvas.drawPath(path, stroke(6, color));
      canvas.drawPath(path, stroke(1.8, Colors.white));
  }
}

void _drawDashed(
  Canvas canvas,
  Path path,
  Paint paint, {
  required double dash,
  required double gap,
}) {
  for (final PathMetric metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += dash + gap) {
      canvas.drawPath(metric.extractPath(d, d + dash), paint);
    }
  }
}

void _drawIcon(Canvas canvas, IconData icon, Offset center, double size, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: size,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

// ---------------------------------------------------------------------------
// ZoneMap
// ---------------------------------------------------------------------------

/// Mapa de progreso del alumno: mapa real de Albacete con las zonas
/// hexagonales translúcidas encima y los recorridos de las clases.
class ZoneMap extends StatefulWidget {
  const ZoneMap({
    super.key,
    required this.zones,
    required this.routes,
    this.selectedId,
    required this.onZoneTap,
    this.showRoutes = true,
    this.highlight,
  });

  final List<Zone> zones;
  final List<GpsRoute> routes;
  final String? selectedId;
  final ValueChanged<Zone> onZoneTap;
  final bool showRoutes;

  /// Si se indica, solo se resaltan las zonas de este nivel; el resto queda en gris.
  final ZoneLevel? highlight;

  @override
  State<ZoneMap> createState() => _ZoneMapState();
}

class _ZoneMapState extends State<ZoneMap> {
  final MapController _mapController = MapController();

  /// Encuadre de todas las zonas con un pequeño margen.
  CameraFit? get _cameraFit => widget.zones.isEmpty
      ? null
      : CameraFit.bounds(bounds: zonesBounds(widget.zones), padding: const EdgeInsets.all(16));

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _center() {
    final fit = _cameraFit;
    if (fit != null) _mapController.fitCamera(fit);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Positioned.fill(
          child: LsMap(
            mapController: _mapController,
            cameraFit: _cameraFit,
            onTap: (point) {
              final zone = zoneAt(point, widget.zones);
              if (zone != null) widget.onZoneTap(zone);
            },
            children: [
              if (widget.showRoutes) _RoutesLayer(routes: widget.routes),
              _ZoneLayer(
                zones: widget.zones,
                selectedId: widget.selectedId,
                onZoneTap: widget.onZoneTap,
                palette: tokens.palette,
                colorScheme: colorScheme,
                highlight: widget.highlight,
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton.filledTonal(
            onPressed: _center,
            icon: const Icon(Icons.center_focus_strong),
            tooltip: 'Centrar el mapa',
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Capa de zonas y recorridos sobre el mapa
// ---------------------------------------------------------------------------

/// Capa que proyecta los hexágonos de las zonas a píxeles y los pinta.
class _ZoneLayer extends StatelessWidget {
  const _ZoneLayer({
    required this.zones,
    required this.selectedId,
    required this.onZoneTap,
    required this.palette,
    required this.colorScheme,
    required this.highlight,
  });

  final List<Zone> zones;
  final String? selectedId;
  final ValueChanged<Zone> onZoneTap;
  final LsPalette palette;
  final ColorScheme colorScheme;
  final ZoneLevel? highlight;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(
        painter: _ZoneMapPainter(
          camera: MapCamera.of(context),
          zones: zones,
          selectedId: selectedId,
          onZoneTap: onZoneTap,
          palette: palette,
          colorScheme: colorScheme,
          highlight: highlight,
        ),
      ),
    );
  }
}

/// Capa con los recorridos GPS de las clases, por las calles por las que se condujo.
class _RoutesLayer extends StatelessWidget {
  const _RoutesLayer({required this.routes});

  final List<GpsRoute> routes;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return PolylineLayer(
      polylines: [
        for (final route in routes)
          if (route.length > 1)
            Polyline(
              points: route,
              color: color.withValues(alpha: 0.85),
              strokeWidth: 4,
              borderColor: Colors.white.withValues(alpha: 0.9),
              borderStrokeWidth: 1.5,
              strokeCap: StrokeCap.round,
              strokeJoin: StrokeJoin.round,
            ),
      ],
    );
  }
}

class _ZoneMapPainter extends CustomPainter {
  _ZoneMapPainter({
    required this.camera,
    required this.zones,
    required this.selectedId,
    required this.onZoneTap,
    required this.palette,
    required this.colorScheme,
    required this.highlight,
  });

  final MapCamera camera;
  final List<Zone> zones;
  final String? selectedId;
  final ValueChanged<Zone> onZoneTap;
  final LsPalette palette;
  final ColorScheme colorScheme;
  final ZoneLevel? highlight;

  Path _path(Zone zone) {
    final vertices = zoneVertices(zone.q, zone.r).map<Offset>(camera.latLngToScreenOffset).toList();
    return Path()..addPolygon(vertices, true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final zone in zones) {
      final level = zone.level;
      final faded = highlight != null && level != highlight;
      paintZoneShape(canvas, _path(zone), level, palette, faded: faded);
    }

    for (final zone in zones) {
      final level = zone.level;
      if (highlight != null && level != highlight) continue;
      final center = camera.latLngToScreenOffset(zoneCenterLatLng(zone.q, zone.r));

      // Borde de selección, por fuera en blanco y por dentro oscuro: se ve sobre cualquier tesela.
      if (zone.id == selectedId) {
        final path = _path(zone);
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = colorScheme.onSurface
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      }

      // Icono del nivel en una chapa blanca con el borde del color de la zona.
      final color = level.colorIn(palette);
      canvas.drawCircle(center, 15, Paint()..color = Colors.white.withValues(alpha: 0.95));
      canvas.drawCircle(
        center,
        15,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      _drawIcon(canvas, level.icon, center, 19, inkOf(color));
    }
  }

  bool _cameraChanged(_ZoneMapPainter old) =>
      old.camera.center != camera.center ||
      old.camera.zoom != camera.zoom ||
      old.camera.rotation != camera.rotation ||
      old.camera.size != camera.size;

  @override
  bool shouldRepaint(_ZoneMapPainter old) =>
      _cameraChanged(old) ||
      old.zones != zones ||
      old.selectedId != selectedId ||
      old.palette != palette ||
      old.colorScheme != colorScheme ||
      old.highlight != highlight;

  @override
  SemanticsBuilderCallback get semanticsBuilder {
    return (Size size) {
      return zones.map<CustomPainterSemantics>((zone) {
        final level = zone.level;
        return CustomPainterSemantics(
          rect: _path(zone).getBounds(),
          key: ValueKey(zone.id),
          properties: SemanticsProperties(
            button: true,
            textDirection: TextDirection.ltr,
            label: '${zone.name}: ${level.label}, ${zone.classes} clases, ${zone.faults} faltas',
            onTap: () => onZoneTap(zone),
          ),
        );
      }).toList();
    };
  }

  @override
  bool shouldRebuildSemantics(_ZoneMapPainter old) =>
      _cameraChanged(old) || old.zones != zones || old.selectedId != selectedId;
}

// ---------------------------------------------------------------------------
// ZoneLegend
// ---------------------------------------------------------------------------

/// Leyenda del mapa: una muestra por nivel con su trama, su borde y su icono, igual que en el
/// mapa. Con [onSelected] cada nivel es un botón que resalta solo sus zonas.
class ZoneLegend extends StatelessWidget {
  const ZoneLegend({super.key, this.counts, this.selected, this.onSelected});

  /// Número de zonas por nivel; si se da, se muestra «Dominada (5)».
  final Map<ZoneLevel, int>? counts;

  /// Nivel resaltado ahora mismo, si lo hay.
  final ZoneLevel? selected;

  /// Al tocar un nivel: su valor, o null si ya estaba elegido (vuelven a verse todas).
  final ValueChanged<ZoneLevel?>? onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final items = ZoneLevel.values.map((level) {
      final count = counts?[level];
      final label = count != null ? '${level.label} ($count)' : level.label;
      final isSelected = selected == level;

      final content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendSwatch(level: level, palette: tokens.palette),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      );

      if (onSelected == null) return content;

      return Semantics(
        button: true,
        selected: isSelected,
        label: label,
        hint: isSelected ? 'Ver todas las zonas' : 'Resaltar solo estas zonas en el mapa',
        excludeSemantics: true,
        onTap: () => onSelected!(isSelected ? null : level),
        child: Material(
          color: isSelected ? scheme.primaryContainer : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSelected ? scheme.primary : tokens.hairline,
              width: isSelected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected!(isSelected ? null : level),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: content),
              ),
            ),
          ),
        ),
      );
    }).toList();

    return Wrap(spacing: 8, runSpacing: 8, children: items);
  }
}

/// Muestra de la leyenda: un cuadrado pintado exactamente como las zonas del mapa.
class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({required this.level, required this.palette});

  final ZoneLevel level;
  final LsPalette palette;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 30,
        height: 30,
        child: CustomPaint(
          painter: _SwatchPainter(level: level, palette: palette),
          child: Center(child: Icon(level.icon, size: 15, color: inkOf(level.colorIn(palette)))),
        ),
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter({required this.level, required this.palette});

  final ZoneLevel level;
  final LsPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)));
    canvas.drawPath(path, Paint()..color = Colors.white);
    paintZoneShape(canvas, path, level, palette);
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.level != level || old.palette != palette;
}
