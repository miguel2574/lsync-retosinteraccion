import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de voz: respuestas habladas.
class VoiceSettingsScreen extends ConsumerWidget {
  const VoiceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);

    return SettingsPage(
      title: 'Voz',
      children: [
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.graphic_eq,
              title: 'Respuestas habladas',
              subtitle: 'La app responde en voz alta',
              value: settings.spokenReplies,
              onChanged: controller.setSpokenReplies,
            ),
          ],
        ),
        const SettingsNote('En la clase, las faltas y los comentarios se confirman en voz alta.'),
      ],
    );
  }
}
