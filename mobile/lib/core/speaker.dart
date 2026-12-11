import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Voz sintetizada. Se abstrae para poder simularla en los tests.
abstract interface class Speaker {
  Future<void> speak(String text);
}

final speakerProvider = Provider<Speaker>((ref) => TtsSpeaker());

/// La voz del móvil, en español.
class TtsSpeaker implements Speaker {
  late final _tts = FlutterTts();
  bool _configured = false;

  @override
  Future<void> speak(String text) async {
    if (!_configured) {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.5);
      _configured = true;
    }
    await _tts.stop();
    await _tts.speak(text);
  }
}

/// Guarda lo que se diría, para los tests.
class RecordingSpeaker implements Speaker {
  final spoken = <String>[];

  @override
  Future<void> speak(String text) async => spoken.add(text);
}
