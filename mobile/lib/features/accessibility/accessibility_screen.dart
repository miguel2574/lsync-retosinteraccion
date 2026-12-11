import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../auth/session.dart';
import '../bookings/bookings_provider.dart';
import 'accessibility_settings.dart';
import 'buttons_settings_screen.dart';
import 'color_settings_screen.dart';
import 'display_settings_screen.dart';
import 'settings_widgets.dart';
import 'text_settings_screen.dart';
import 'voice_settings_screen.dart';

/// Pantalla 7: ajustes y accesibilidad.
///
/// Menú principal: perfiles rápidos, una tarjeta por submenú con el resumen de
/// su valor actual y la cuenta. Cada submenú es su propia pantalla.
class AccessibilityScreen extends ConsumerWidget {
  const AccessibilityScreen({super.key});

  /// Borrar lo guardado no se puede deshacer: pide confirmación.
  Future<void> _resetDemo(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Restablecer los datos de demo?'),
        content: const Text(
          'Se borrarán las reservas y las clases grabadas en este móvil, con sus recorridos y '
          'sus notas. No se puede deshacer.',
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true) return;
    ref.read(bookingsProvider.notifier).resetToDemo();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Datos de demo restablecidos.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final controller = ref.read(accessibilityProvider.notifier);
    final current = AccessibilityProfile.matching(settings);

    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

    return SettingsPage(
      title: 'Ajustes y accesibilidad',
      children: [
        const SettingsGroupHeader('Perfiles rápidos'),
        _profilesRow(AccessibilityProfile.values.sublist(0, 2), current, controller),
        const SizedBox(height: 8),
        _profilesRow(AccessibilityProfile.values.sublist(2, 4), current, controller),
        if (current == null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Personalizado: has cambiado ajustes sueltos',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        const SettingsGroupHeader('Personalizar'),
        SettingsMenuCard(
          icon: Icons.text_fields,
          title: 'Texto y lectura',
          summary: settings.textSummary,
          onTap: () => open(const TextSettingsScreen()),
        ),
        SettingsMenuCard(
          icon: Icons.contrast,
          title: 'Pantalla',
          summary: settings.displaySummary,
          onTap: () => open(const DisplaySettingsScreen()),
        ),
        SettingsMenuCard(
          icon: Icons.touch_app_outlined,
          title: 'Botones y motricidad',
          summary: settings.buttonsSummary,
          onTap: () => open(const ButtonsSettingsScreen()),
        ),
        SettingsMenuCard(
          icon: Icons.palette_outlined,
          title: 'Color',
          summary: settings.colorSummary,
          onTap: () => open(const ColorSettingsScreen()),
        ),
        SettingsMenuCard(
          icon: Icons.graphic_eq,
          title: 'Voz',
          summary: settings.voiceSummary,
          onTap: () => open(const VoiceSettingsScreen()),
        ),
        const SizedBox(height: 24),
        const SettingsGroupHeader('Cuenta'),
        SettingsGroup(
          children: [
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar sesión'),
              onTap: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                ref.read(sessionProvider.notifier).logout();
              },
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt),
              title: const Text('Restablecer los datos de demo'),
              subtitle: const Text('Borra las reservas y clases guardadas en este móvil'),
              onTap: () => _resetDemo(context, ref),
            ),
          ],
        ),
      ],
    );
  }

  Widget _profilesRow(
    List<AccessibilityProfile> profiles,
    AccessibilityProfile? current,
    AccessibilityController controller,
  ) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < profiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _ProfileCard(
                key: ValueKey('profile-${profiles[i].name}'),
                profile: profiles[i],
                selected: current == profiles[i],
                onTap: () => controller.applyProfile(profiles[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tarjeta pulsable de un perfil rápido. El perfil activo se marca con borde y
/// check.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    super.key,
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final AccessibilityProfile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '${profile.label}. ${profile.description}',
      excludeSemantics: true,
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: selected
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.radius),
                side: BorderSide(color: scheme.primary, width: 2),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: tokens.controlHeight),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(profile.label, style: theme.textTheme.titleMedium)),
                      if (selected) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.check_circle,
                          size: 22,
                          color: scheme.primary,
                          semanticLabel: 'Seleccionado',
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile.description,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
