import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Reconocimiento de voz (voz a texto). Se abstrae para poder simularlo en los tests.
abstract interface class SpeechListener {
  /// Prepara el micrófono. Es `false` si no hay permiso o el móvil no reconoce voz.
  Future<bool> init();

  /// Escucha una frase. [onPartial] recibe el texto mientras la persona habla.
  /// Devuelve la frase completa, o `null` si no se oyó nada.
  Future<String?> listen({required void Function(String text) onPartial});

  Future<void> stop();
}

final speechListenerProvider = Provider<SpeechListener>((ref) => SttListener());

/// El reconocedor de voz de Android, en español.
class SttListener implements SpeechListener {
  final _stt = SpeechToText();
  bool? _ready;
  Completer<String?>? _pending;
  String _last = '';

  void _finish(String? text) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete(text);
  }

  @override
  Future<bool> init() async {
    return _ready ??= await _stt.initialize(
      onError: (_) => _finish(_last.isEmpty ? null : _last),
      onStatus: (status) {
        if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) {
          _finish(_last.isEmpty ? null : _last);
        }
      },
    );
  }

  @override
  Future<String?> listen({required void Function(String text) onPartial}) async {
    if (!await init()) return null;
    _finish(null);
    _last = '';
    final pending = _pending = Completer<String?>();
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'es_ES',
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        _last = result.recognizedWords;
        onPartial(_last);
        if (result.finalResult) _finish(_last);
      },
    );
    return pending.future;
  }

  @override
  Future<void> stop() => _stt.stop();
}

/// Devuelve las frases que se le dan, para los tests.
class FakeListener implements SpeechListener {
  FakeListener(this.phrases, {this.available = true});

  /// Lo que "oirá" en cada escucha, por orden.
  final List<String?> phrases;
  final bool available;
  int heard = 0;

  @override
  Future<bool> init() async => available;

  @override
  Future<String?> listen({required void Function(String text) onPartial}) async {
    final text = heard < phrases.length ? phrases[heard] : null;
    heard++;
    if (text != null) onPartial(text);
    return text;
  }

  @override
  Future<void> stop() async {}
}
