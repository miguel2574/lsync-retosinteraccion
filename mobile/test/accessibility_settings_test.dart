import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sin preferencias guardadas devuelve los valores por defecto', () async {
    final container = await _container();
    expect(container.read(accessibilityProvider), const AccessibilitySettings());
  });

  test('un setter cambia el estado, persiste y un contenedor nuevo lo lee', () async {
    final container = await _container();
    container.read(accessibilityProvider.notifier).setBoldText(true);
    container.read(accessibilityProvider.notifier).setTextSize(TextSize.large);

    expect(container.read(accessibilityProvider).boldText, isTrue);
    expect(container.read(accessibilityProvider).textSize, TextSize.large);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('a11y.boldText'), isTrue);
    expect(prefs.getString('a11y.textSize'), 'large');

    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    expect(second.read(accessibilityProvider).boldText, isTrue);
    expect(second.read(accessibilityProvider).textSize, TextSize.large);
  });

  test('un textSize desconocido cae en normal', () async {
    final container = await _container({'a11y.textSize': 'gigante'});
    expect(container.read(accessibilityProvider).textSize, TextSize.normal);
  });

  test('setColorVision cambia el estado y guarda en preferencias', () async {
    final container = await _container();
    container.read(accessibilityProvider.notifier).setColorVision(ColorVision.deuteranopia);

    expect(container.read(accessibilityProvider).colorVision, ColorVision.deuteranopia);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('a11y.colorVision'), 'deuteranopia');

    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    expect(second.read(accessibilityProvider).colorVision, ColorVision.deuteranopia);
  });

  test('preferencias iniciales leen colorVision y valor desconocido cae en standard', () async {
    final containerTritanopia = await _container({'a11y.colorVision': 'tritanopia'});
    expect(containerTritanopia.read(accessibilityProvider).colorVision, ColorVision.tritanopia);

    final containerUnknown = await _container({'a11y.colorVision': 'xxx'});
    expect(containerUnknown.read(accessibilityProvider).colorVision, ColorVision.standard);
  });

  test('setControlSize y setMotorMode cambian el estado y guardan en preferencias', () async {
    final container = await _container();
    final controller = container.read(accessibilityProvider.notifier);
    controller.setControlSize(ControlSize.large);
    controller.setMotorMode(true);

    expect(container.read(accessibilityProvider).controlSize, ControlSize.large);
    expect(container.read(accessibilityProvider).motorMode, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('a11y.controlSize'), 'large');
    expect(prefs.getBool('a11y.motorMode'), isTrue);

    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    expect(second.read(accessibilityProvider).controlSize, ControlSize.large);
    expect(second.read(accessibilityProvider).motorMode, isTrue);
  });

  test(
    'preferencias iniciales leen controlSize y motorMode y valor desconocido cae en normal',
    () async {
      final containerCustom = await _container({
        'a11y.controlSize': 'compact',
        'a11y.motorMode': true,
      });
      expect(containerCustom.read(accessibilityProvider).controlSize, ControlSize.compact);
      expect(containerCustom.read(accessibilityProvider).motorMode, isTrue);

      final containerUnknown = await _container({'a11y.controlSize': 'xxx'});
      expect(containerUnknown.read(accessibilityProvider).controlSize, ControlSize.normal);
    },
  );

  test(
    'cada perfil aplica su fila, conserva la voz, mantiene la paleta y matching lo reconoce',
    () async {
      const base = AccessibilitySettings(spokenReplies: false, colorVision: ColorVision.protanopia);

      final expected = <AccessibilityProfile, AccessibilitySettings>{
        AccessibilityProfile.standard: base,
        AccessibilityProfile.lowVision: base.copyWith(
          textSize: TextSize.extraLarge,
          boldText: true,
          highContrast: true,
          solidGlass: true,
          plainBackground: true,
          controlSize: ControlSize.large,
        ),
        AccessibilityProfile.motor: base.copyWith(
          reduceMotion: true,
          controlSize: ControlSize.large,
          motorMode: true,
        ),
        AccessibilityProfile.easyRead: base.copyWith(
          textSize: TextSize.large,
          boldText: true,
          easyReading: true,
          reduceMotion: true,
          solidGlass: true,
          plainBackground: true,
          controlSize: ControlSize.large,
        ),
      };

      for (final entry in expected.entries) {
        final container = await _container();
        final controller = container.read(accessibilityProvider.notifier);
        controller.apply(base);
        controller.applyProfile(entry.key);

        final state = container.read(accessibilityProvider);
        expect(state, entry.value, reason: '${entry.key}');
        expect(state.spokenReplies, isFalse, reason: '${entry.key} conserva la voz');
        expect(
          state.colorVision,
          ColorVision.protanopia,
          reason: '${entry.key} conserva la paleta de color',
        );
        expect(AccessibilityProfile.matching(state), entry.key);
      }
    },
  );

  test('tras cambiar un ajuste suelto matching devuelve null', () async {
    final container = await _container();
    final controller = container.read(accessibilityProvider.notifier);
    controller.applyProfile(AccessibilityProfile.standard);
    expect(
      AccessibilityProfile.matching(container.read(accessibilityProvider)),
      AccessibilityProfile.standard,
    );

    controller.setBoldText(true);
    expect(AccessibilityProfile.matching(container.read(accessibilityProvider)), isNull);
  });

  test('los resúmenes del menú usan los textos esperados', () async {
    const defaults = AccessibilitySettings();
    expect(defaults.textSummary, 'Normal');
    expect(defaults.displaySummary, 'Estándar');
    expect(defaults.voiceSummary, 'Activadas');
    expect(defaults.colorSummary, 'Estándar');
    expect(defaults.buttonsSummary, 'Normales');

    const custom = AccessibilitySettings(
      textSize: TextSize.large,
      boldText: true,
      highContrast: true,
      plainBackground: true,
      spokenReplies: false,
      colorVision: ColorVision.monochrome,
      controlSize: ControlSize.compact,
      motorMode: true,
    );
    expect(custom.textSummary, 'Grande · negrita');
    expect(custom.displaySummary, 'Alto contraste · Fondo liso');
    expect(custom.voiceSummary, 'Desactivadas');
    expect(custom.colorSummary, 'Escala de grises');
    expect(custom.buttonsSummary, 'Compactos · modo motricidad');

    final motorSettings = AccessibilityProfile.motor.applyTo(defaults);
    expect(motorSettings.buttonsSummary, 'Grandes · modo motricidad');
  });
}
