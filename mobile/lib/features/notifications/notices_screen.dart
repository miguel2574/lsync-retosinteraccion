import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout.dart';
import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import '../auth/session.dart';

/// Pantalla 6: avisos de la autoescuela (distintos para el alumno y para el profesor).
class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final instructor = ref.watch(sessionProvider).user?.isInstructor ?? false;
    final notices = instructor ? demoInstructorNotices : demoNotices;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      // En horizontal o en tablet, los avisos van de dos en dos.
      body: AdaptiveList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        header: const [
          InfoBanner(
            icon: Icons.notifications_active_outlined,
            title: 'Notificaciones activadas en este móvil',
          ),
          SizedBox(height: 12),
        ],
        children: [
          for (final n in notices)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                container: true,
                label: '${n.unread ? 'Sin leer. ' : ''}${n.title}. ${n.body}. ${n.when}',
                excludeSemantics: true,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconCircle(icon: n.icon),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.title,
                                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(n.body, style: text.bodyMedium),
                              const SizedBox(height: 4),
                              Text(
                                n.when,
                                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        if (n.unread)
                          Padding(
                            padding: const EdgeInsets.only(left: 8, top: 6),
                            child: Icon(Icons.circle, size: 10, color: scheme.primary),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
