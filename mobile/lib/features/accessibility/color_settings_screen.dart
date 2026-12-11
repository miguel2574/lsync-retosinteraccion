import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bookings/month_calendar.dart';
import 'accessibility_settings.dart';
import 'settings_widgets.dart';

/// Submenú de ajustes de tipo de visión del color y daltonismo (reto 1).
class ColorSettingsScreen extends ConsumerWidget {
  const ColorSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);

    return SettingsPage(
      title: 'Color',
      children: [
        const SettingsGroupHeader('Tipo de visión del color'),
        RadioGroup<ColorVision>(
          groupValue: settings.colorVision,
          onChanged: (value) {
            if (value != null) controller.setColorVision(value);
          },
          child: SettingsGroup(
            children: [
              for (final v in ColorVision.values)
                RadioListTile<ColorVision>(
                  value: v,
                  title: Text(v.label),
                  subtitle: Text(v.description),
                ),
            ],
          ),
        ),
        const SettingsNote(
          'Las rayas, los puntos y los iconos se ven siempre, con cualquier paleta.',
        ),
        const SettingsGroupHeader('Vista previa'),
        const SettingsGroup(
          children: [Padding(padding: EdgeInsets.all(16), child: CalendarLegend())],
        ),
      ],
    );
  }
}
