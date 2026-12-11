import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/listener.dart';
import '../../core/speaker.dart';
import '../../core/theme.dart';
import '../accessibility/accessibility_settings.dart';
import 'voice_commands.dart';

/// Abre la hoja «Te escucho…», escucha una frase y devuelve la orden que ha entendido.
/// Si no la entiende, lo dice en la propia hoja y deja repetir. [examples] son frases que
/// funcionan en la pantalla desde la que se abre.
Future<VoiceCommand?> showVoiceSheet(BuildContext context, {required List<String> examples}) {
  return showModalBottomSheet<VoiceCommand>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _VoiceSheet(examples: examples),
  );
}

enum _Phase { listening, notUnderstood, help, unavailable }

class _VoiceSheet extends ConsumerStatefulWidget {
  const _VoiceSheet({required this.examples});

  final List<String> examples;

  @override
  ConsumerState<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<_VoiceSheet> {
  _Phase _phase = _Phase.listening;
  String _heard = '';
  late final SpeechListener _listener = ref.read(speechListenerProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_listen());
  }

  @override
  void dispose() {
    unawaited(_listener.stop());
    super.dispose();
  }

  Future<void> _listen() async {
    final listener = _listener;
    setState(() {
      _phase = _Phase.listening;
      _heard = '';
    });
    if (!await listener.init()) {
      if (mounted) setState(() => _phase = _Phase.unavailable);
      return;
    }
    final text = await listener.listen(
      onPartial: (t) {
        if (mounted) setState(() => _heard = t);
      },
    );
    if (!mounted) return;
    final command = parseCommand(text ?? '', now: ref.read(nowProvider));
    switch (command) {
      case HelpCommand():
        setState(() => _phase = _Phase.help);
      case UnknownCommand():
        setState(() {
          _heard = text ?? '';
          _phase = _Phase.notUnderstood;
        });
        if (ref.read(accessibilityProvider).spokenReplies) {
          unawaited(ref.read(speakerProvider).speak('No te he entendido. Prueba otra vez.'));
        }
      default:
        Navigator.pop(context, command);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final tokens = LsTokens.of(context);
    final listening = _phase == _Phase.listening;

    final title = switch (_phase) {
      _Phase.listening => 'Te escucho…',
      _Phase.notUnderstood => 'No te he entendido',
      _Phase.help => 'Puedes decir',
      _Phase.unavailable => 'El micrófono no está disponible',
    };
    final subtitle = switch (_phase) {
      _Phase.listening => _heard.isEmpty ? 'Habla cuando quieras' : '«$_heard»',
      _Phase.notUnderstood => _heard.isEmpty ? 'No he oído nada.' : 'He oído «$_heard».',
      _Phase.help => 'Estas frases funcionan en esta pantalla.',
      _Phase.unavailable =>
        'Da permiso de micrófono a LSync en los ajustes del móvil y vuelve a intentarlo.',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Lo de arriba se desplaza si no cabe (en horizontal o con texto grande); los
            // botones quedan siempre a la vista.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: listening ? scheme.primary : scheme.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Icon(
                              listening ? Icons.mic : Icons.mic_off_outlined,
                              size: 40,
                              color: listening ? scheme.onPrimary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Column(
                        children: [
                          Text(title, textAlign: TextAlign.center, style: text.headlineSmall),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (!listening && _phase != _Phase.unavailable) ...[
                      const SizedBox(height: 16),
                      for (final e in widget.examples)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.record_voice_over_outlined,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text('«$e»', style: text.bodyLarge)),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: tokens.controlHeight,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                ),
                if (!listening) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: tokens.controlHeight,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.mic),
                        label: const Text('Repetir'),
                        onPressed: _listen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
