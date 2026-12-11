import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Navegador de la app, para que el mando pueda volver atrás desde fuera de las pantallas.
final appNavigatorKey = GlobalKey<NavigatorState>();

/// Pasa a `true` en cuanto se pulsa un botón de mando: a partir de ahí las pantallas
/// enseñan qué hace cada botón.
final gamepadSeenProvider = StateProvider<bool>((ref) => false);

/// Botones de un mando de Xbox (o cualquier mando estándar) tal como los entrega Android.
final gamepadButtons = {
  LogicalKeyboardKey.gameButtonA,
  LogicalKeyboardKey.gameButtonB,
  LogicalKeyboardKey.gameButtonX,
  LogicalKeyboardKey.gameButtonY,
  LogicalKeyboardKey.gameButtonLeft1,
  LogicalKeyboardKey.gameButtonRight1,
  LogicalKeyboardKey.gameButtonStart,
  LogicalKeyboardKey.gameButtonSelect,
};

/// Botones propios de una pantalla. Devuelve `true` si la pantalla ha usado el botón.
typedef GamepadHandler = bool Function(LogicalKeyboardKey button);

final _screenHandlers = <GamepadHandler>[];

/// Una pantalla toma los botones del mando mientras está abierta (la última que se
/// registra va primero). Hay que quitarla con [removeGamepadHandler] al cerrarla.
void addGamepadHandler(GamepadHandler handler) => _screenHandlers.add(handler);

void removeGamepadHandler(GamepadHandler handler) => _screenHandlers.remove(handler);

/// La cruceta (y el joystick izquierdo, que Android convierte en cruceta).
final _dpad = {
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
};

/// Control de toda la app con un mando (reto 14). La cruceta mueve el foco y A pulsa
/// (los atajos que Flutter ya trae para teclado), B vuelve atrás y LB / RB saltan al
/// elemento anterior o siguiente. Además pinta un marco grueso alrededor del elemento
/// enfocado: sin él no se sabe dónde está el mando. Las pantallas pueden quedarse antes
/// que esto con botones propios (la clase en curso usa A, X, Y y Menú para anotar).
class GamepadControl extends ConsumerStatefulWidget {
  const GamepadControl({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<GamepadControl> createState() => _GamepadControlState();
}

class _GamepadControlState extends ConsumerState<GamepadControl> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;
    final isButton = gamepadButtons.contains(key);
    if (!isButton && !_dpad.contains(key)) return false;
    if (isButton && !ref.read(gamepadSeenProvider)) {
      ref.read(gamepadSeenProvider.notifier).state = true;
    }
    if (isButton) {
      for (final handler in _screenHandlers.reversed) {
        if (handler(key)) return true;
      }
    }

    final focus = FocusManager.instance.primaryFocus;
    // Nada enfocado todavía: el primer botón lleva el foco al primer elemento.
    final nothingFocused = focus == null || focus is FocusScopeNode;
    if (key == LogicalKeyboardKey.gameButtonB) {
      appNavigatorKey.currentState?.maybePop();
      return true;
    }
    if (key == LogicalKeyboardKey.gameButtonLeft1) {
      focus?.previousFocus();
      return true;
    }
    if (key == LogicalKeyboardKey.gameButtonRight1) {
      focus?.nextFocus();
      return true;
    }
    if (nothingFocused && (_dpad.contains(key) || key == LogicalKeyboardKey.gameButtonA)) {
      (focus ?? FocusManager.instance.rootScope).nextFocus();
      return true;
    }
    // A y la cruceta siguen su camino hasta los atajos de Flutter (activar y mover foco).
    return false;
  }

  @override
  Widget build(BuildContext context) => _FocusRing(child: widget.child);
}

/// Marco alrededor del elemento enfocado, solo cuando se maneja con mando o teclado.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.child});

  final Widget child;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  Rect? _rect;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChange);
    FocusManager.instance.addHighlightModeListener(_onHighlightChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChange);
    FocusManager.instance.removeHighlightModeListener(_onHighlightChange);
    super.dispose();
  }

  bool get _visible =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional &&
      FocusManager.instance.primaryFocus is! FocusScopeNode;

  void _onHighlightChange(FocusHighlightMode _) => _onFocusChange();

  // Se recoloca después del fotograma: el foco puede haber hecho desplazar la lista.
  void _onFocusChange() {
    _update();
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted) return;
    Rect? rect;
    final box = FocusManager.instance.primaryFocus?.context?.findRenderObject();
    final self = context.findRenderObject();
    if (_visible && box is RenderBox && box.attached && self is RenderBox && box.hasSize) {
      final topLeft = box.localToGlobal(Offset.zero, ancestor: self);
      rect = topLeft & box.size;
    }
    if (rect != _rect) setState(() => _rect = rect);
  }

  @override
  Widget build(BuildContext context) {
    final rect = _rect;
    final color = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (_) {
            if (_rect != null) WidgetsBinding.instance.addPostFrameCallback((_) => _update());
            return false;
          },
          child: widget.child,
        ),
        if (rect != null)
          Positioned.fromRect(
            rect: rect.inflate(4),
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color, width: 4),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12)],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
