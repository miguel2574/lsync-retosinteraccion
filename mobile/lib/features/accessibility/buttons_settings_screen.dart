import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../context/context_settings.dart';
import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de tamaño de botones y motricidad (reto 7).
class ButtonsSettingsScreen extends ConsumerWidget {
  const ButtonsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);

    return SettingsPage(
      title: 'Botones y motricidad',
      children: [
        const SettingsGroupHeader('Tamaño de los botones'),
        RadioGroup<ControlSize>(
          groupValue: settings.controlSize,
          onChanged: (value) {
            if (value != null) controller.setControlSize(value);
          },
          child: SettingsGroup(
            children: [
              for (final v in ControlSize.values)
                RadioListTile<ControlSize>(
                  value: v,
                  title: Text(v.label),
                  subtitle: Text(v.description),
                ),
            ],
          ),
        ),
        const SettingsNote('Ningún botón baja de 48 dp, ni siquiera en compacto.'),
        const SettingsGroupHeader('Vista previa'),
        SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.warning_amber_rounded),
                label: const Text('Botón de ejemplo'),
              ),
            ),
          ],
        ),
        const SettingsGroupHeader('En la clase'),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.accessible,
              title: 'Modo motricidad',
              subtitle: 'Dos botones gigantes, teclas de volumen, vibración y voz',
              value: settings.motorMode,
              onChanged: controller.setMotorMode,
            ),
            SettingsSwitchTile(
              icon: Icons.directions_car_outlined,
              title: 'Adaptar la clase a la marcha',
              subtitle: 'En marcha, botones grandes y confirmación por voz; parado, los temas',
              value: ref.watch(contextSettingsProvider).adaptToDriving,
              onChanged: ref.read(contextSettingsProvider.notifier).setAdaptToDriving,
            ),
          ],
        ),
        const SettingsNote(
          'En la clase, bajar el volumen anota una falta y subirlo, un comentario. '
          'También sirve un mando Bluetooth.',
        ),
        const SettingsGroupHeader('Mando de juego'),
        const SettingsGroup(
          children: [
            _ButtonRow(button: 'Cruceta', action: 'Moverse por la pantalla'),
            _ButtonRow(button: 'A', action: 'Pulsar · en la clase, anotar falta'),
            _ButtonRow(button: 'B', action: 'Volver atrás'),
            _ButtonRow(button: 'X', action: 'En la clase, anotar comentario'),
            _ButtonRow(button: 'Y', action: 'En la clase, hablar'),
            _ButtonRow(button: 'LB / RB', action: 'Anterior / siguiente · en la clase, tema'),
            _ButtonRow(button: 'Menú', action: 'En la clase, terminar'),
          ],
        ),
        const SettingsNote(
          'Conecta un mando de Xbox (o el Xbox Adaptive Controller) por Bluetooth desde los '
          'ajustes del móvil. Se puede usar toda la app sin tocar la pantalla.',
        ),
      ],
    );
  }
}

/// Fila de la tabla de botones del mando: el botón y lo que hace.
class _ButtonRow extends StatelessWidget {
  const _ButtonRow({required this.button, required this.action});

  final String button;
  final String action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '$button: $action',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(button, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Expanded(child: Text(action, style: text.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
