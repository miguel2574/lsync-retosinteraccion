import 'package:flutter/material.dart';

import 'theme.dart';

/// Fondo de todas las pantallas. Si `LsTokens.plainBackground` es true pinta solo
/// un `ColoredBox` con `scheme.surface` (sin la ilustración de carreteras).
/// En el caso estándar dibuja manchas difuminadas, dos carreteras y una ruta en
/// vectores (sin imágenes), sin desenfoque en tiempo real.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = LsTokens.of(context);

    if (tokens.plainBackground) {
      return ColoredBox(color: scheme.surface, child: child);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              painter: RoadArtPainter(
                base: scheme.surface,
                accent: scheme.primary,
                dark: scheme.brightness == Brightness.dark,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class RoadArtPainter extends CustomPainter {
  RoadArtPainter({required this.base, required this.accent, required this.dark});

  final Color base;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    // Manchas de color: azul (la marca), verde, ámbar y violeta, muy difuminadas
    void blob(double x, double y, double radius, Color color, double alpha) {
      final r = radius * w;
      canvas.drawCircle(
        Offset(x * w, y * h),
        r,
        Paint()
          ..color = color.withValues(alpha: dark ? alpha * 1.3 : alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.55),
      );
    }

    blob(1.0, 0.02, 0.75, accent, 0.30);
    blob(0.05, 0.58, 0.65, const Color(0xFF1D9E75), 0.24);
    blob(0.95, 0.88, 0.6, const Color(0xFFF2A65A), 0.28);
    blob(0.15, 0.08, 0.45, const Color(0xFF7F77DD), 0.16);

    // Dos carreteras que cruzan la mitad de abajo (arriba va el texto)
    final road1 = Path()
      ..moveTo(-0.1 * w, 0.78 * h)
      ..cubicTo(0.35 * w, 0.98 * h, 0.55 * w, 0.40 * h, 1.1 * w, 0.52 * h);
    final road2 = Path()
      ..moveTo(0.20 * w, 1.05 * h)
      ..cubicTo(0.30 * w, 0.75 * h, 0.80 * w, 0.72 * h, 0.92 * w, 0.30 * h);

    final asphalt = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.085
      ..color = dark ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.6);
    final dashes = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = dark
          ? Colors.white.withValues(alpha: 0.16)
          : const Color(0xFF111114).withValues(alpha: 0.10);

    for (final road in [road2, road1]) {
      canvas.drawPath(road, asphalt);
      for (final metric in road.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 32) {
          canvas.drawPath(metric.extractPath(d, d + 16), dashes);
        }
      }
    }

    // La ruta de una clase, por la primera carretera, con inicio y final
    final metric = road1.computeMetrics().first;
    final start = metric.length * 0.18;
    final end = metric.length * 0.62;
    canvas.drawPath(
      metric.extractPath(start, end),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5
        ..color = accent.withValues(alpha: dark ? 0.75 : 0.55),
    );
    final from = metric.getTangentForOffset(start)!.position;
    final to = metric.getTangentForOffset(end)!.position;
    canvas.drawCircle(
      from,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = accent.withValues(alpha: dark ? 0.75 : 0.55),
    );
    canvas.drawCircle(to, 9, Paint()..color = Colors.white.withValues(alpha: dark ? 0.8 : 1));
    canvas.drawCircle(to, 6, Paint()..color = accent.withValues(alpha: dark ? 0.9 : 0.75));
  }

  @override
  bool shouldRepaint(RoadArtPainter old) =>
      old.base != base || old.accent != accent || old.dark != dark;
}
