import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/speaker.dart';

import 'helpers.dart';

/// Entra como Pepe y empieza la clase de hoy. La clase en curso tiene un reloj:
/// no se puede esperar a que la pantalla "se asiente".
Future<void> _startLesson(WidgetTester tester) async {
  await signIn(tester, 'pepe');
  await tester.tap(find.text('Iniciar clase'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Comenzar clase'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Anota un evento con uno de los botones de la clase.
Future<void> _annotate(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
}

/// Termina la clase para que no quede el reloj en marcha.
Future<void> _finishLesson(WidgetTester tester) async {
  await tester.tap(find.text('Terminar clase'));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('Terminar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cada falta y comentario se dicen en voz alta', (tester) async {
    final container = await pumpApp(tester);
    await _startLesson(tester);

    await _annotate(tester, 'Falta');
    await _annotate(tester, 'Falta');
    await _annotate(tester, 'Comentario');

    expect((container.read(speakerProvider) as RecordingSpeaker).spoken, [
      'Falta anotada. Llevas 1 falta.',
      'Falta anotada. Llevas 2 faltas.',
      'Comentario anotado.',
    ]);

    await _finishLesson(tester);
  });

  testWidgets('con las respuestas habladas apagadas no se dice nada', (tester) async {
    // Sin adaptar la clase a la marcha: en marcha se confirmaría por voz igualmente.
    final container = await pumpApp(
      tester,
      prefs: {'a11y.spokenReplies': false, 'context.adaptToDriving': false},
    );
    await _startLesson(tester);

    await _annotate(tester, 'Falta');
    await _annotate(tester, 'Comentario');

    expect((container.read(speakerProvider) as RecordingSpeaker).spoken, isEmpty);

    await _finishLesson(tester);
  });

  testWidgets('la falta vibra fuerte y el comentario suave', (tester) async {
    await pumpApp(tester);
    final vibrations = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') {
        vibrations.add(call.arguments as String?);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _startLesson(tester);
    await _annotate(tester, 'Falta');
    await _annotate(tester, 'Comentario');

    expect(vibrations, ['HapticFeedbackType.heavyImpact', 'HapticFeedbackType.mediumImpact']);

    await _finishLesson(tester);
  });
}
