import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de texto y lectura: tamaño del texto, negrita y
/// lectura fácil.
class TextSettingsScreen extends ConsumerWidget {
  const TextSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);

    return SettingsPage(
      title: 'Texto y lectura',
      children: [
        const SettingsGroupHeader('Tamaño del texto'),
        RadioGroup<TextSize>(
          groupValue: settings.textSize,
          onChanged: (value) {
            if (value != null) controller.setTextSize(value);
          },
          child: SettingsGroup(
            children: [
              for (final size in TextSize.values)
                RadioListTile<TextSize>(value: size, title: Text(size.label)),
            ],
          ),
        ),
        const SettingsGroupHeader('Estilo'),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.format_bold,
              title: 'Texto en negrita',
              subtitle: 'Letras más gruesas',
              value: settings.boldText,
              onChanged: controller.setBoldText,
            ),
            SettingsSwitchTile(
              icon: Icons.menu_book_outlined,
              title: 'Lectura fácil',
              subtitle: 'Más espacio entre líneas y letras',
              value: settings.easyReading,
              onChanged: controller.setEasyReading,
            ),
          ],
        ),
        const SettingsGroupHeader('Vista previa'),
        SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Tu próxima clase es el martes a las 10:00.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
