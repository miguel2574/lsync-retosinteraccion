import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:light/light.dart';

import '../accessibility/accessibility_settings.dart';

/// Sensor de luz ambiente del móvil, en lux. Se abstrae para simularlo en los tests.
abstract interface class LightSensor {
  Stream<int> get lux;
}

final lightSensorProvider = Provider<LightSensor>((ref) => DeviceLightSensor());

/// El sensor de luz de Android. Si el móvil no tiene, el flujo no emite nada.
class DeviceLightSensor implements LightSensor {
  @override
  Stream<int> get lux => Light().lightSensorStream.handleError((Object _) {});
}

/// Luz controlada a mano, para los tests.
class FakeLightSensor implements LightSensor {
  final _controller = StreamController<int>.broadcast();

  void emit(int lux) => _controller.add(lux);

  @override
  Stream<int> get lux => _controller.stream;
}

/// Ajustes de adaptación al contexto (reto 10). Los dos vienen activados.
class ContextSettings {
  const ContextSettings({this.autoNight = true, this.adaptToDriving = true});

  /// Oscurecer la app cuando hay poca luz (de noche, en un túnel o un garaje).
  final bool autoNight;

  /// En la clase, cambiar la interfaz según el coche esté en marcha o parado.
  final bool adaptToDriving;
}

final contextSettingsProvider = NotifierProvider<ContextSettingsController, ContextSettings>(
  ContextSettingsController.new,
);

class ContextSettingsController extends Notifier<ContextSettings> {
  static const _night = 'context.autoNight';
  static const _driving = 'context.adaptToDriving';

  @override
  ContextSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return ContextSettings(
      autoNight: prefs.getBool(_night) ?? true,
      adaptToDriving: prefs.getBool(_driving) ?? true,
    );
  }

  void setAutoNight(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_night, value);
    state = ContextSettings(autoNight: value, adaptToDriving: state.adaptToDriving);
  }

  void setAdaptToDriving(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_driving, value);
    state = ContextSettings(autoNight: state.autoNight, adaptToDriving: value);
  }
}

/// Por debajo de esta luz se pasa a modo noche, y por encima de [dayLux] se vuelve.
/// Los dos umbrales distintos evitan que la pantalla parpadee al pasar junto a una farola.
const nightLux = 10;
const dayLux = 40;

/// `true` si la app tiene que verse en modo noche ahora mismo.
final nightModeProvider = NotifierProvider<NightModeController, bool>(NightModeController.new);

class NightModeController extends Notifier<bool> {
  @override
  bool build() {
    if (!ref.watch(contextSettingsProvider.select((s) => s.autoNight))) return false;
    final subscription = ref.watch(lightSensorProvider).lux.listen((lux) {
      if (lux < nightLux && !state) state = true;
      if (lux > dayLux && state) state = false;
    });
    ref.onDispose(subscription.cancel);
    return false;
  }
}
