import 'package:flutter/material.dart';

/// Tramas para distinguir estados sin depender solo del color.
/// Las comparten el calendario y el mapa de zonas.
enum FillPattern { solid, stripes, dots, crosshatch }

/// Devuelve negro o blanco, el que tenga más contraste WCAG con [background].
Color foregroundOn(Color background) {
  final luminance = background.computeLuminance();
  final blackContrast = (luminance + 0.05) / 0.05;
  final whiteContrast = 1.05 / (luminance + 0.05);
  return blackContrast >= whiteContrast ? Colors.black : Colors.white;
}

/// Dibuja solo la textura de [pattern], recortada a [area].
void paintPattern(Canvas canvas, Path area, FillPattern pattern, Color ink, {double gap = 7}) {
  if (pattern == FillPattern.solid) return;

  final bounds = area.getBounds();
  final h = bounds.height;
  final paint = Paint()
    ..color = ink
    ..strokeWidth = 2;

  canvas.save();
  canvas.clipPath(area);

  switch (pattern) {
    case FillPattern.solid:
      break;
    case FillPattern.stripes:
      for (var x = bounds.left - h; x <= bounds.right; x += gap) {
        canvas.drawLine(Offset(x, bounds.top), Offset(x + h, bounds.bottom), paint);
      }
    case FillPattern.crosshatch:
      for (var x = bounds.left - h; x <= bounds.right; x += gap) {
        canvas.drawLine(Offset(x, bounds.top), Offset(x + h, bounds.bottom), paint);
        canvas.drawLine(Offset(x, bounds.bottom), Offset(x + h, bounds.top), paint);
      }
    case FillPattern.dots:
      for (var y = bounds.top + gap / 2; y < bounds.bottom; y += gap) {
        for (var x = bounds.left + gap / 2; x < bounds.right; x += gap) {
          canvas.drawCircle(Offset(x, y), 1.6, paint);
        }
      }
  }

  canvas.restore();
}

/// Relleno de color con textura encima, dentro de un rectángulo redondeado.
class PatternBox extends StatelessWidget {
  const PatternBox({
    super.key,
    required this.color,
    required this.pattern,
    this.borderRadius = 6,
    this.child,
    this.size,
  });

  final Color color;
  final FillPattern pattern;
  final double borderRadius;
  final Widget? child;
  final Size? size;

  @override
  Widget build(BuildContext context) {
    final box = CustomPaint(
      size: Size.infinite,
      painter: _PatternBoxPainter(color: color, pattern: pattern, borderRadius: borderRadius),
      child: child,
    );
    if (size == null) return box;
    return SizedBox(width: size!.width, height: size!.height, child: box);
  }
}

class _PatternBoxPainter extends CustomPainter {
  _PatternBoxPainter({required this.color, required this.pattern, required this.borderRadius});

  final Color color;
  final FillPattern pattern;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(borderRadius));
    canvas.drawRRect(rrect, Paint()..color = color);
    final ink = foregroundOn(color).withValues(alpha: 0.55);
    paintPattern(canvas, Path()..addRRect(rrect), pattern, ink);
  }

  @override
  bool shouldRepaint(_PatternBoxPainter old) =>
      old.color != color || old.pattern != pattern || old.borderRadius != borderRadius;
}
