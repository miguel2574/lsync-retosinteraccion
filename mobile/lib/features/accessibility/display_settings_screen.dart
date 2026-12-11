import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../context/context_settings.dart';
import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de pantalla: alto contraste, reducir animaciones,
/// cristal sólido y fondo liso.
class DisplaySettingsScreen extends ConsumerWidget {
  const DisplaySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);
    final highContrast = settings.highContrast;

    return SettingsPage(
      title: 'Pantalla',
      children: [
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.contrast,
              title: 'Alto contraste',
              subtitle: 'Colores con el máximo contraste',
              value: highContrast,
              onChanged: controller.setHighContrast,
            ),
            SettingsSwitchTile(
              icon: Icons.motion_photos_off_outlined,
              title: 'Reducir animaciones',
              subtitle: 'Sin transiciones ni efectos de movimiento',
              value: settings.reduceMotion,
              onChanged: controller.setReduceMotion,
            ),
            SettingsSwitchTile(
              icon: Icons.layers_outlined,
              title: 'Cristal sólido',
              subtitle: highContrast
                  ? 'Incluido en alto contraste'
                  : 'Tarjetas opacas, sin transparencias',
              value: highContrast ? true : settings.solidGlass,
              onChanged: highContrast ? null : controller.setSolidGlass,
            ),
            SettingsSwitchTile(
              icon: Icons.wallpaper_outlined,
              title: 'Fondo liso',
              subtitle: highContrast
                  ? 'Incluido en alto contraste'
                  : 'Sin la ilustración de carreteras',
              value: highContrast ? true : settings.plainBackground,
              onChanged: highContrast ? null : controller.setPlainBackground,
            ),
          ],
        ),
        const SettingsGroupHeader('Según el entorno'),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.nightlight_outlined,
              title: 'Modo noche automático',
              subtitle:
                  'Con poca luz (de noche, en un túnel) la app se oscurece para no deslumbrar',
              value: ref.watch(contextSettingsProvider).autoNight,
              onChanged: ref.read(contextSettingsProvider.notifier).setAutoNight,
            ),
          ],
        ),
        const SettingsNote('Usa el sensor de luz del móvil. Vuelve al modo claro cuando hay luz.'),
      ],
    );
  }
}
