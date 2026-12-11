import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Se sobrescribe en main() con la instancia ya cargada.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider no inicializado'),
);

/// Tamaño del texto de toda la app.
enum TextSize {
  small('Pequeño', 0.85),
  normal('Normal', 1.0),
  large('Grande', 1.2),
  extraLarge('Muy grande', 1.4);

  const TextSize(this.label, this.scale);
  final String label;
  final double scale;
}

/// Tamaño de botones y controles. Ninguno baja de 48 dp.
enum ControlSize {
  compact('Compactos', 'Más contenido en pantalla'),
  normal('Normales', 'Tamaño recomendado'),
  large('Grandes', 'Más fáciles de pulsar');

  const ControlSize(this.label, this.description);
  final String label;
  final String description;
}

/// Tipo de visión del color para adaptar la paleta de la app.
enum ColorVision {
  standard('Estándar', 'Colores habituales'),
  protanopia('Protanopia', 'Dificultad con el rojo'),
  deuteranopia('Deuteranopia', 'Dificultad con el verde'),
  tritanopia('Tritanopia', 'Dificultad con el azul y el amarillo'),
  monochrome('Escala de grises', 'Sin colores (acromatopsia)');

  const ColorVision(this.label, this.description);
  final String label;
  final String description;
}

@immutable
class AccessibilitySettings {
  const AccessibilitySettings({
    this.textSize = TextSize.normal,
    this.boldText = false,
    this.easyReading = false,
    this.highContrast = false,
    this.reduceMotion = false,
    this.solidGlass = false,
    this.plainBackground = false,
    this.spokenReplies = true,
    this.colorVision = ColorVision.standard,
    this.controlSize = ControlSize.normal,
    this.motorMode = false,
  });

  final TextSize textSize;
  final bool boldText;
  final bool easyReading;
  final bool highContrast;
  final bool reduceMotion;
  final bool solidGlass;
  final bool plainBackground;
  final bool spokenReplies;
  final ColorVision colorVision;
  final ControlSize controlSize;
  final bool motorMode;

  AccessibilitySettings copyWith({
    TextSize? textSize,
    bool? boldText,
    bool? easyReading,
    bool? highContrast,
    bool? reduceMotion,
    bool? solidGlass,
    bool? plainBackground,
    bool? spokenReplies,
    ColorVision? colorVision,
    ControlSize? controlSize,
    bool? motorMode,
  }) => AccessibilitySettings(
    textSize: textSize ?? this.textSize,
    boldText: boldText ?? this.boldText,
    easyReading: easyReading ?? this.easyReading,
    highContrast: highContrast ?? this.highContrast,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    solidGlass: solidGlass ?? this.solidGlass,
    plainBackground: plainBackground ?? this.plainBackground,
    spokenReplies: spokenReplies ?? this.spokenReplies,
    colorVision: colorVision ?? this.colorVision,
    controlSize: controlSize ?? this.controlSize,
    motorMode: motorMode ?? this.motorMode,
  );

  /// Resumen del submenú de texto y lectura.
  String get textSummary {
    final parts = <String>[textSize.label];
    if (boldText) parts.add('negrita');
    if (easyReading) parts.add('lectura fácil');
    return parts.join(' · ');
  }

  /// Resumen del submenú de pantalla.
  String get displaySummary {
    final parts = <String>[
      if (highContrast) 'Alto contraste',
      if (reduceMotion) 'Sin animaciones',
      if (solidGlass) 'Cristal sólido',
      if (plainBackground) 'Fondo liso',
    ];
    return parts.isEmpty ? 'Estándar' : parts.join(' · ');
  }

  /// Resumen del submenú de voz.
  String get voiceSummary => spokenReplies ? 'Activadas' : 'Desactivadas';

  /// Resumen del submenú de color.
  String get colorSummary => colorVision.label;

  /// Resumen del submenú de botones y motricidad.
  String get buttonsSummary =>
      motorMode ? '${controlSize.label} · modo motricidad' : controlSize.label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccessibilitySettings &&
          other.textSize == textSize &&
          other.boldText == boldText &&
          other.easyReading == easyReading &&
          other.highContrast == highContrast &&
          other.reduceMotion == reduceMotion &&
          other.solidGlass == solidGlass &&
          other.plainBackground == plainBackground &&
          other.spokenReplies == spokenReplies &&
          other.colorVision == colorVision &&
          other.controlSize == controlSize &&
          other.motorMode == motorMode;

  @override
  int get hashCode => Object.hash(
    textSize,
    boldText,
    easyReading,
    highContrast,
    reduceMotion,
    solidGlass,
    plainBackground,
    spokenReplies,
    colorVision,
    controlSize,
    motorMode,
  );
}

/// Perfiles rápidos: un toque ajusta varias opciones a la vez. Después se puede
/// retocar cada una por separado.
enum AccessibilityProfile {
  standard('Estándar', 'Diseño moderno, con transparencias'),
  lowVision('Baja visión', 'Texto muy grande, alto contraste y sin transparencias'),
  motor('Motricidad', 'Botones grandes, modo motricidad y sin animaciones'),
  easyRead('Lectura fácil', 'Texto grande, negrita y sin distracciones');

  const AccessibilityProfile(this.label, this.description);
  final String label;
  final String description;

  /// Fija los ajustes de texto, pantalla y botones; la voz y la paleta de color se mantienen.
  AccessibilitySettings applyTo(AccessibilitySettings s) => switch (this) {
    standard => s.copyWith(
      textSize: TextSize.normal,
      boldText: false,
      easyReading: false,
      highContrast: false,
      reduceMotion: false,
      solidGlass: false,
      plainBackground: false,
      controlSize: ControlSize.normal,
      motorMode: false,
    ),
    lowVision => s.copyWith(
      textSize: TextSize.extraLarge,
      boldText: true,
      easyReading: false,
      highContrast: true,
      reduceMotion: false,
      solidGlass: true,
      plainBackground: true,
      controlSize: ControlSize.large,
      motorMode: false,
    ),
    motor => s.copyWith(
      textSize: TextSize.normal,
      boldText: false,
      easyReading: false,
      highContrast: false,
      reduceMotion: true,
      solidGlass: false,
      plainBackground: false,
      controlSize: ControlSize.large,
      motorMode: true,
    ),
    easyRead => s.copyWith(
      textSize: TextSize.large,
      boldText: true,
      easyReading: true,
      highContrast: false,
      reduceMotion: true,
      solidGlass: true,
      plainBackground: true,
      controlSize: ControlSize.large,
      motorMode: false,
    ),
  };

  /// El perfil que coincide exactamente con los ajustes actuales (si alguno).
  static AccessibilityProfile? matching(AccessibilitySettings s) {
    for (final profile in values) {
      if (profile.applyTo(s) == s) return profile;
    }
    return null;
  }
}

final accessibilityProvider = NotifierProvider<AccessibilityController, AccessibilitySettings>(
  AccessibilityController.new,
);

class AccessibilityController extends Notifier<AccessibilitySettings> {
  static const _prefix = 'a11y.';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AccessibilitySettings build() {
    const d = AccessibilitySettings();
    return AccessibilitySettings(
      textSize: TextSize.values.asNameMap()[_prefs.getString('${_prefix}textSize')] ?? d.textSize,
      boldText: _prefs.getBool('${_prefix}boldText') ?? d.boldText,
      easyReading: _prefs.getBool('${_prefix}easyReading') ?? d.easyReading,
      highContrast: _prefs.getBool('${_prefix}highContrast') ?? d.highContrast,
      reduceMotion: _prefs.getBool('${_prefix}reduceMotion') ?? d.reduceMotion,
      solidGlass: _prefs.getBool('${_prefix}solidGlass') ?? d.solidGlass,
      plainBackground: _prefs.getBool('${_prefix}plainBackground') ?? d.plainBackground,
      spokenReplies: _prefs.getBool('${_prefix}spokenReplies') ?? d.spokenReplies,
      colorVision:
          ColorVision.values.asNameMap()[_prefs.getString('${_prefix}colorVision')] ??
          d.colorVision,
      controlSize:
          ControlSize.values.asNameMap()[_prefs.getString('${_prefix}controlSize')] ??
          d.controlSize,
      motorMode: _prefs.getBool('${_prefix}motorMode') ?? d.motorMode,
    );
  }

  /// Guarda y aplica unos ajustes completos.
  void apply(AccessibilitySettings s) {
    _prefs
      ..setString('${_prefix}textSize', s.textSize.name)
      ..setBool('${_prefix}boldText', s.boldText)
      ..setBool('${_prefix}easyReading', s.easyReading)
      ..setBool('${_prefix}highContrast', s.highContrast)
      ..setBool('${_prefix}reduceMotion', s.reduceMotion)
      ..setBool('${_prefix}solidGlass', s.solidGlass)
      ..setBool('${_prefix}plainBackground', s.plainBackground)
      ..setBool('${_prefix}spokenReplies', s.spokenReplies)
      ..setString('${_prefix}colorVision', s.colorVision.name)
      ..setString('${_prefix}controlSize', s.controlSize.name)
      ..setBool('${_prefix}motorMode', s.motorMode);
    state = s;
  }

  void applyProfile(AccessibilityProfile profile) => apply(profile.applyTo(state));

  void setTextSize(TextSize value) => apply(state.copyWith(textSize: value));

  void setBoldText(bool value) => apply(state.copyWith(boldText: value));

  void setEasyReading(bool value) => apply(state.copyWith(easyReading: value));

  void setHighContrast(bool value) => apply(state.copyWith(highContrast: value));

  void setReduceMotion(bool value) => apply(state.copyWith(reduceMotion: value));

  void setSolidGlass(bool value) => apply(state.copyWith(solidGlass: value));

  void setPlainBackground(bool value) => apply(state.copyWith(plainBackground: value));

  void setSpokenReplies(bool value) => apply(state.copyWith(spokenReplies: value));

  void setColorVision(ColorVision value) => apply(state.copyWith(colorVision: value));

  void setControlSize(ControlSize value) => apply(state.copyWith(controlSize: value));

  void setMotorMode(bool value) => apply(state.copyWith(motorMode: value));
}
