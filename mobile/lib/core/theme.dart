import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../features/accessibility/accessibility_settings.dart';
import 'app_background.dart';
import 'palette.dart';

/// Valores de diseño que no están en ThemeData. Se leen con `LsTokens.of(context)`.
@immutable
class LsTokens extends ThemeExtension<LsTokens> {
  const LsTokens({
    this.controlHeight = 54,
    this.primaryActionHeight = 76,
    this.iconSize = 26,
    this.radius = 24,
    this.card = const Color(0xADFFFFFF),
    this.cardOpaque = Colors.white,
    this.hairline = const Color(0xFFE4E4E9),
    this.ink = const Color(0xFF111114),
    this.onInk = Colors.white,
    this.glassBorder = const Color(0xB3FFFFFF),
    this.plainBackground = false,
    this.palette = LsPalette.standard,
  });

  /// Alto de botones normales y campos.
  final double controlHeight;

  /// Alto de las acciones principales de la clase (Falta, Comentario, Terminar).
  final double primaryActionHeight;
  final double iconSize;

  /// Radio de tarjetas y superficies grandes.
  final double radius;

  /// Fondo de tarjetas, listas y baldosas (translúcido sobre el fondo ilustrado).
  final Color card;

  /// Fondo opaco para lo que flota sobre el contenido (diálogos, hojas).
  final Color cardOpaque;
  final Color hairline;

  /// Color de la acción principal de cada pantalla.
  final Color ink;
  final Color onInk;
  final Color glassBorder;

  /// Si es true, AppBackdrop pinta solo un ColoredBox (sin RoadArtPainter).
  final bool plainBackground;

  /// Paleta de colores para estados del calendario y zonas del mapa.
  final LsPalette palette;

  static LsTokens of(BuildContext context) =>
      Theme.of(context).extension<LsTokens>() ?? const LsTokens();

  @override
  LsTokens copyWith() => this;

  @override
  LsTokens lerp(LsTokens? other, double t) => t < 0.5 || other == null ? this : other;
}

LsTokens _tokens(AccessibilitySettings a11y, ColorScheme scheme) {
  final hc = a11y.highContrast;
  final dark = scheme.brightness == Brightness.dark;
  final card = (a11y.solidGlass || hc)
      ? scheme
            .surfaceContainerLowest // opaco
      : dark
      ? const Color(0xD91F1F26)
      : const Color(0xADFFFFFF); // translúcido como la base
  return LsTokens(
    controlHeight: switch (a11y.controlSize) {
      ControlSize.compact => 48,
      ControlSize.normal => 54,
      ControlSize.large => 68,
    },
    primaryActionHeight: switch (a11y.controlSize) {
      ControlSize.compact => 64,
      ControlSize.normal => 76,
      ControlSize.large => 96,
    },
    iconSize: switch (a11y.controlSize) {
      ControlSize.compact => 22,
      ControlSize.normal => 26,
      ControlSize.large => 36,
    },
    card: card,
    cardOpaque: scheme.surfaceContainerLowest,
    hairline: hc
        ? scheme.onSurface
        : dark
        ? const Color(0xFF3A3A44)
        : const Color(0xFFE4E4E9),
    // En modo noche la acción principal es clara sobre fondo oscuro.
    ink: hc
        ? scheme.primary
        : dark
        ? const Color(0xFFE8E8ED)
        : const Color(0xFF111114),
    onInk: hc
        ? scheme.onPrimary
        : dark
        ? const Color(0xFF111114)
        : Colors.white,
    glassBorder: hc
        ? scheme.onSurface
        : dark
        ? const Color(0x33FFFFFF)
        : const Color(0xB3FFFFFF),
    plainBackground: a11y.plainBackground || hc,
    palette: LsPalette.of(a11y.colorVision),
  );
}

const _scheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0B57D0),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFE8F0FE),
  onPrimaryContainer: Color(0xFF0842A0),
  secondary: Color(0xFF111114),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xFFEDEDF0),
  onSecondaryContainer: Color(0xFF111114),
  tertiary: Color(0xFF8A5300),
  onTertiary: Colors.white,
  tertiaryContainer: Color(0xFFFFEDD5),
  onTertiaryContainer: Color(0xFF5C3700),
  error: Color(0xFFC8281C),
  onError: Colors.white,
  errorContainer: Color(0xFFFEE4E2),
  onErrorContainer: Color(0xFF7A271A),
  surface: Color(0xFFF4F4F6),
  onSurface: Color(0xFF111114),
  onSurfaceVariant: Color(0xFF5C5C66),
  surfaceContainerLowest: Colors.white,
  surfaceContainerLow: Color(0xFFFAFAFB),
  surfaceContainer: Color(0xFFEDEDF0),
  surfaceContainerHigh: Color(0xFFE6E6EA),
  surfaceContainerHighest: Color(0xFFDEDEE3),
  outline: Color(0xFF8E8E98),
  outlineVariant: Color(0xFFE2E2E7),
  inverseSurface: Color(0xFF26262B),
  onInverseSurface: Color(0xFFF2F2F5),
  inversePrimary: Color(0xFF8AB4F8),
);

/// Modo noche (reto 10): colores oscuros y apagados para no deslumbrar conduciendo.
const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF8AB4F8),
  onPrimary: Color(0xFF062E6F),
  primaryContainer: Color(0xFF0842A0),
  onPrimaryContainer: Color(0xFFD3E3FD),
  secondary: Color(0xFFE8E8ED),
  onSecondary: Color(0xFF111114),
  secondaryContainer: Color(0xFF2E2E36),
  onSecondaryContainer: Color(0xFFE8E8ED),
  tertiary: Color(0xFFFFB95C),
  onTertiary: Color(0xFF452B00),
  tertiaryContainer: Color(0xFF5C3700),
  onTertiaryContainer: Color(0xFFFFDDB3),
  error: Color(0xFFF2B8B5),
  onError: Color(0xFF601410),
  errorContainer: Color(0xFF8C1D18),
  onErrorContainer: Color(0xFFF9DEDC),
  surface: Color(0xFF111114),
  onSurface: Color(0xFFE8E8ED),
  onSurfaceVariant: Color(0xFFB4B4BE),
  surfaceContainerLowest: Color(0xFF1B1B21),
  surfaceContainerLow: Color(0xFF1F1F26),
  surfaceContainer: Color(0xFF26262E),
  surfaceContainerHigh: Color(0xFF2E2E36),
  surfaceContainerHighest: Color(0xFF383841),
  outline: Color(0xFF8E8E98),
  outlineVariant: Color(0xFF3A3A44),
  inverseSurface: Color(0xFFE8E8ED),
  onInverseSurface: Color(0xFF26262B),
  inversePrimary: Color(0xFF0B57D0),
);

/// Pone el fondo ilustrado detrás de cada pantalla y delega la animación.
class _WithBackdrop extends PageTransitionsBuilder {
  const _WithBackdrop(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    AppBackdrop(child: child),
  );
}

/// Sin animación al cambiar de pantalla (ajuste "Reducir animaciones").
class _NoTransitions extends PageTransitionsBuilder {
  const _NoTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => AppBackdrop(child: child);
}

/// [dark]: modo noche, que activa el sensor de luz (reto 10). Con alto contraste se usa
/// la variante oscura de alto contraste.
ThemeData buildTheme([
  AccessibilitySettings a11y = const AccessibilitySettings(),
  bool dark = false,
]) {
  final hc = a11y.highContrast;
  final scheme = switch ((hc, dark)) {
    (true, true) => const ColorScheme.highContrastDark(),
    (true, false) => const ColorScheme.highContrastLight(),
    (false, true) => _darkScheme,
    (false, false) => _scheme,
  };
  final tokens = _tokens(a11y, scheme);
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);

  TextStyle? withEasyReading(TextStyle? s) =>
      a11y.easyReading ? s?.copyWith(height: 1.5, letterSpacing: 0.3) : s;

  final textTheme = base.textTheme.copyWith(
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: a11y.easyReading ? 0 : -0.6,
      height: 1.15,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: a11y.easyReading ? 0 : -0.4,
      height: 1.15,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: a11y.easyReading ? 0 : -0.2,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: withEasyReading(base.textTheme.bodyLarge),
    bodyMedium: withEasyReading(base.textTheme.bodyMedium),
    bodySmall: withEasyReading(base.textTheme.bodySmall),
  );

  final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  final buttonText = (textTheme.labelLarge ?? const TextStyle()).copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  final hairlineSide = BorderSide(color: tokens.hairline, width: hc ? 2 : 1);

  PageTransitionsBuilder androidTransition;
  PageTransitionsBuilder iosTransition;
  if (a11y.reduceMotion) {
    androidTransition = const _NoTransitions();
    iosTransition = const _NoTransitions();
  } else {
    androidTransition = const _WithBackdrop(FadeForwardsPageTransitionsBuilder());
    iosTransition = const _WithBackdrop(CupertinoPageTransitionsBuilder());
  }

  return base.copyWith(
    textTheme: textTheme,
    extensions: [tokens],
    // El fondo lo pone cada pantalla (ilustración o color liso)
    scaffoldBackgroundColor: Colors.transparent,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: a11y.reduceMotion ? NoSplash.splashFactory : null,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {TargetPlatform.android: androidTransition, TargetPlatform.iOS: iosTransition},
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      color: tokens.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radius),
        side: hc ? hairlineSide : BorderSide(color: tokens.glassBorder),
      ),
    ),
    listTileTheme: ListTileThemeData(shape: controlShape),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: hairlineSide),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: hairlineSide,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: Size(64, tokens.controlHeight),
        shape: controlShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(64, tokens.controlHeight),
        shape: controlShape,
        textStyle: buttonText,
        side: hairlineSide.copyWith(color: scheme.outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: Size(48, tokens.controlHeight < 56 ? 48 : tokens.controlHeight - 8),
        shape: controlShape,
        textStyle: buttonText.copyWith(fontSize: 15),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48), iconSize: tokens.iconSize),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: controlShape),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.cardOpaque,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dividerTheme: DividerThemeData(color: tokens.hairline, space: 1),
  );
}
