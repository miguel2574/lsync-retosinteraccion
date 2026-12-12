import 'package:flutter/widgets.dart';

/// Tamaños de ventana de Material Design (reto 15): compacto (móvil en vertical),
/// mediano (móvil en horizontal, tablet pequeña) y expandido (tablet grande).
enum WindowClass { compact, medium, expanded }

WindowClass windowClassOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width < 600) return WindowClass.compact;
  if (width < 840) return WindowClass.medium;
  return WindowClass.expanded;
}

/// Más ancho que alto: el móvil en el soporte del salpicadero o una tablet tumbada.
bool isLandscape(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height;
}

/// Pantalla baja (menos de 480 dp de alto): el móvil tumbado. Solo ahí se compacta todo
/// para que quepa; una tablet en horizontal tiene alto de sobra.
bool isShortScreen(BuildContext context) => MediaQuery.sizeOf(context).height < 480;

/// Ancho máximo del contenido de lectura: en una tablet las tarjetas no se estiran de
/// lado a lado (las líneas muy largas cuestan de leer).
const maxContentWidth = 720.0;

/// Centra [child] y lo limita a [maxContentWidth].
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}

/// Lista de una pantalla que en horizontal o en tablet (600 dp o más) se reparte en dos
/// columnas en vez de estirarse de lado a lado.
///
/// * Con [splitAt], los elementos hasta ese índice van a la izquierda y el resto a la
///   derecha (por ejemplo, el calendario a un lado y las clases del día al otro).
/// * Sin él, los elementos se colocan de dos en dos, como una cuadrícula de tarjetas, debajo
///   de [header], que ocupa todo el ancho.
class AdaptiveList extends StatelessWidget {
  const AdaptiveList({
    super.key,
    required this.children,
    this.header = const [],
    this.splitAt,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
  });

  final List<Widget> children;
  final List<Widget> header;
  final int? splitAt;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (windowClassOf(context) == WindowClass.compact) {
      return ListView(padding: padding, children: [...header, ...children]);
    }
    final split = splitAt;
    if (split != null) {
      final all = [...header, ...children];
      final at = (split + header.length).clamp(0, all.length);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(padding: padding.copyWith(right: 8), children: all.sublist(0, at)),
          ),
          Expanded(
            child: ListView(padding: padding.copyWith(left: 8), children: all.sublist(at)),
          ),
        ],
      );
    }
    return ListView(
      padding: padding,
      children: [
        ...header,
        for (var i = 0; i < children.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: children[i]),
                const SizedBox(width: 12),
                Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
              ],
            ),
          ),
      ],
    );
  }
}
