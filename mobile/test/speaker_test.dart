import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/speaker.dart';

void main() {
  test('RecordingSpeaker almacena lo que se habla', () async {
    final speaker = RecordingSpeaker();
    expect(speaker.spoken, isEmpty);
    await speaker.speak('Hola');
    await speaker.speak('Falta leve');
    expect(speaker.spoken, ['Hola', 'Falta leve']);
  });

  test('speakerProvider proporciona un Speaker por defecto', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final speaker = container.read(speakerProvider);
    expect(speaker, isA<TtsSpeaker>());
  });
}
