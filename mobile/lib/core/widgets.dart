import 'package:flutter/material.dart';

import 'layout.dart';
import 'theme.dart';

/// Mensaje de error que TalkBack anuncia automáticamente al aparecer.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.error_outline, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message!,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Acción de la pantalla de inicio: baldosa con icono, título y descripción.
/// [wide] la pone a todo el ancho (inicio del alumno); si no, va en un [ActionGrid].
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.description,
    this.primary = false,
    this.wide = false,
    this.large = false,
  });

  final IconData icon;
  final String label;
  final String? description;
  final VoidCallback onPressed;

  /// La acción principal de la pantalla: en negro.
  final bool primary;
  final bool wide;

  /// Baldosa alta (tablet en horizontal): icono y textos más grandes para llenarla.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final text = Theme.of(context).textTheme;
    final bg = primary ? tokens.ink : tokens.card;
    final fg = primary ? tokens.onInk : Theme.of(context).colorScheme.onSurface;
    final muted = primary
        ? fg.withValues(alpha: 0.85)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final titleStyle = (large ? text.headlineSmall : (wide ? text.titleLarge : text.titleMedium))
        ?.copyWith(color: fg, fontWeight: FontWeight.w700);

    // En la acción principal ancha el icono va junto al título, como en el prototipo; con el
    // móvil tumbado, en todas las anchas, para que quepan sin desplazar.
    final landscape = isShortScreen(context);
    final inlineIcon = wide && (primary || landscape);
    final Widget heading = inlineIcon
        ? Row(
            children: [
              Icon(icon, size: tokens.iconSize + 2, color: fg),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: titleStyle)),
            ],
          )
        : Text(label, style: titleStyle);

    return Semantics(
      button: true,
      label: label,
      hint: description,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius),
          side: primary ? BorderSide.none : BorderSide(color: tokens.glassBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            // Con el móvil tumbado sin alto mínimo: la altura de la pantalla es lo que falta.
            constraints: BoxConstraints(minHeight: wide || landscape ? 0 : 140),
            child: Padding(
              padding: large
                  ? const EdgeInsets.all(24)
                  : EdgeInsets.symmetric(horizontal: 16, vertical: wide && !landscape ? 20 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!inlineIcon) ...[
                    Icon(icon, size: tokens.iconSize * (large ? 2 : 1), color: fg),
                    SizedBox(height: wide ? 8 : 12),
                  ],
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      heading,
                      if (description != null) ...[
                        SizedBox(height: inlineIcon ? 10 : 4),
                        Text(
                          description!,
                          style:
                              (large ? text.bodyLarge : (wide ? text.bodyMedium : text.bodySmall))
                                  ?.copyWith(color: muted),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Color de texto legible sobre un fondo claro teñido de [color]: el mismo tono, oscurecido.
Color inkOf(Color color) {
  final hsl = HSLColor.fromColor(color);
  return hsl.lightness <= 0.32 ? color : hsl.withLightness(0.32).toColor();
}

/// Pastilla de estado con icono y texto ("Realizada", "Falta", "Hoy"…). El estado nunca va
/// solo en el color: lleva siempre su icono y su palabra.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.plain = false,
  });

  final String label;
  final Color color;
  final IconData? icon;

  /// Sin fondo, solo icono y texto (para las tarjetas del historial).
  final bool plain;

  @override
  Widget build(BuildContext context) {
    // Sobre fondo oscuro (modo noche) el tono se aclara en vez de oscurecerse.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hsl = HSLColor.fromColor(color);
    final fg = !dark
        ? inkOf(color)
        : hsl.lightness >= 0.78
        ? color
        : hsl.withLightness(0.78).toColor();
    final style = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(label, style: style)),
      ],
    );
    if (plain) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: content,
      ),
    );
  }
}

/// Icono (o inicial de una persona) dentro de un círculo teñido con el color de la marca.
class IconCircle extends StatelessWidget {
  const IconCircle({super.key, this.icon, this.letter, this.size = 44});

  final IconData? icon;
  final String? letter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
        child: letter != null
            ? Text(
                letter!,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              )
            : Icon(icon, size: size * 0.5, color: scheme.onPrimaryContainer),
      ),
    );
  }
}

/// Dato pequeño con icono ("18,4 km", "2 faltas"). El icono es decorativo.
class MetaItem extends StatelessWidget {
  const MetaItem({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 18, color: style?.color)),
        const SizedBox(width: 5),
        Text(text, style: style),
      ],
    );
  }
}

enum BannerTone { info, warning }

/// Franja de aviso con icono: azul (informativa) o ámbar (algo que atender ya).
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = BannerTone.info,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final BannerTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = LsTokens.of(context);
    final text = Theme.of(context).textTheme;
    final warning = tone == BannerTone.warning;
    final bg = warning ? scheme.tertiaryContainer : scheme.primaryContainer;
    final fg = warning ? scheme.onTertiaryContainer : scheme.onPrimaryContainer;
    final big = subtitle != null;

    return Semantics(
      button: onTap != null,
      label: subtitle == null ? title : '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(big ? tokens.radius : 16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: big ? 16 : 10),
              child: Row(
                children: [
                  Icon(icon, color: fg, size: big ? 28 : 20),
                  SizedBox(width: big ? 14 : 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: (big ? text.titleMedium : text.bodyMedium)?.copyWith(
                            color: fg,
                            fontWeight: big ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        if (subtitle != null)
                          Text(subtitle!, style: text.bodyMedium?.copyWith(color: fg)),
                      ],
                    ),
                  ),
                  if (onTap != null) Icon(Icons.chevron_right, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Línea pequeña con icono bajo el título de una pantalla ("Te quedan 6 clases en tu bono").
class ScreenHint extends StatelessWidget {
  const ScreenHint({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// Coloca las [ActionTile] por parejas, con la misma altura en cada fila.
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.children, this.columns = 2, this.fill = false});

  final List<Widget> children;

  /// Baldosas por fila (más en horizontal, para no estirarlas).
  final int columns;

  /// Las filas se reparten todo el alto disponible (tablet en horizontal) en vez de
  /// ocupar solo lo que miden.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    Widget row(Widget child) => fill ? Expanded(child: child) : IntrinsicHeight(child: child);
    return Column(
      children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) const SizedBox(height: gap),
          row(
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) const SizedBox(width: gap),
                  Expanded(child: j < children.length ? children[j] : const SizedBox()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Bloque de contenido con título e icono (tarjeta de cristal con el fondo ilustrado).
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 22, color: scheme.primary),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Cifra con su etiqueta (para paneles de datos). Los lectores leen "Etiqueta: valor".
class StatValue extends StatelessWidget {
  const StatValue({
    super.key,
    required this.label,
    required this.value,
    this.large = false,
    this.center = false,
  });

  final String label;
  final String value;
  final bool large;

  /// Centra el valor y la etiqueta en la columna que los contiene.
  final bool center;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final align = center ? TextAlign.center : TextAlign.start;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            textAlign: align,
            style: (large ? text.headlineSmall : text.titleMedium)?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            textAlign: align,
            style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Marca de LSync: un cuadrado redondeado con una carretera que termina en un punto,
/// como las rutas de las clases.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.ink,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: CustomPaint(
          painter: _BrandPainter(road: tokens.onInk, accent: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class _BrandPainter extends CustomPainter {
  _BrandPainter({required this.road, required this.accent});

  final Color road;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.24, w * 0.80)
      ..cubicTo(w * 0.24, w * 0.50, w * 0.76, w * 0.62, w * 0.72, w * 0.30);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.13
        ..color = road,
    );
    canvas.drawCircle(Offset(w * 0.72, w * 0.26), w * 0.11, Paint()..color = accent);
    canvas.drawCircle(Offset(w * 0.72, w * 0.26), w * 0.045, Paint()..color = road);
  }

  @override
  bool shouldRepaint(_BrandPainter old) => old.road != road || old.accent != accent;
}
