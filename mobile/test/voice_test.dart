import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/listener.dart';
import 'package:lsync/core/speaker.dart';

import 'helpers.dart';

void main() {
  testWidgets('el alumno reserva por voz y confirma en el diálogo de siempre', (tester) async {
    await pumpApp(tester, listener: FakeListener(['Reservar el jueves a las diez']));
    await signIn(tester, 'maikol');

    await tester.tap(find.text('Hablar'));
    await tester.pumpAndSettle();

    expect(find.text('Clases futuras'), findsOneWidget);
    expect(find.text('¿Reservar esta clase?'), findsOneWidget);
    expect(find.textContaining('10:00'), findsWidgets);
    await tester.tap(find.text('Reservar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Clase reservada'), findsOneWidget);
  });

  testWidgets('si no entiende la frase lo dice y deja repetir', (tester) async {
    final container = await pumpApp(
      tester,
      listener: FakeListener(['pon música', 'abre el historial']),
      prefs: {'a11y.spokenReplies': true},
    );
    await signIn(tester, 'maikol');

    await tester.tap(find.text('Hablar'));
    await tester.pumpAndSettle();
    expect(find.text('No te he entendido'), findsOneWidget);
    expect(find.text('He oído «pon música».'), findsOneWidget);
    expect(find.text('«Abre el historial»'), findsOneWidget);
    final speaker = container.read(speakerProvider) as RecordingSpeaker;
    expect(speaker.spoken.last, contains('No te he entendido'));

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();
    expect(find.text('Historial de clases'), findsOneWidget);
  });

  testWidgets('sin micrófono explica cómo darle permiso', (tester) async {
    await pumpApp(tester, listener: FakeListener(const [], available: false));
    await signIn(tester, 'maikol');

    await tester.tap(find.text('Hablar'));
    await tester.pumpAndSettle();
    expect(find.text('El micrófono no está disponible'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('El micrófono no está disponible'), findsNothing);
  });

  testWidgets('el profesor anota una falta con su tema y pregunta cuántas lleva', (tester) async {
    final container = await pumpApp(
      tester,
      listener: FakeListener(['Falta, rotonda', '¿Cuántas faltas llevo?']),
    );
    await signIn(tester, 'pepe');
    await tester.tap(find.text('Iniciar clase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comenzar clase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.text('Hablar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Falta anotada'), findsOneWidget);
    expect(find.textContaining('Rotondas'), findsWidgets);

    await tester.tap(find.text('Hablar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Llevas 1 falta.'), findsOneWidget);
    final speaker = container.read(speakerProvider) as RecordingSpeaker;
    expect(speaker.spoken.last, 'Llevas 1 falta.');

    // Terminar la clase con el botón para no dejar el reloj en marcha.
    await tester.tap(find.text('Terminar clase'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Terminar'));
    await tester.pump(const Duration(milliseconds: 500));
  });
}
