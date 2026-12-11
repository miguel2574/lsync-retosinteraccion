import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/lessons/models.dart';
import 'package:lsync/features/voice/voice_commands.dart';

import 'helpers.dart';

/// testNow es el martes 10 de noviembre de 2026.
VoiceCommand parse(String text) => parseCommand(text, now: testNow);

void main() {
  test('normaliza tildes, mayúsculas y signos', () {
    expect(normalize('¡Falta, ROTONDA!'), 'falta rotonda');
    expect(normalize('¿Cuántas faltas llevo?'), 'cuantas faltas llevo');
  });

  test('entiende las anotaciones de la clase con su tema', () {
    final fault = parse('Falta, rotonda') as AnnotateCommand;
    expect(fault.kind, EventKind.fault);
    expect(fault.topic, 'Rotondas');

    final comment = parse('comentario: frenó tarde') as AnnotateCommand;
    expect(comment.kind, EventKind.comment);
    expect(comment.topic, 'Frenado');

    expect((parse('falta') as AnnotateCommand).topic, isNull);
    expect((parse('falta en el ceda el paso') as AnnotateCommand).topic, 'Señales');
  });

  test('guarda lo dictado después de "falta" o "comentario" como nota', () {
    final fault = parse('Falta, no ha mirado el retrovisor antes de girar.') as AnnotateCommand;
    expect(fault.note, 'No ha mirado el retrovisor antes de girar');
    expect(fault.topic, 'Retrovisores');

    expect(
      (parse('comentario: muy buena incorporación') as AnnotateCommand).note,
      'Muy buena incorporación',
    );
    // Si la frase no empieza por la palabra clave, se guarda entera.
    expect(
      (parse('ha hecho una falta en la rotonda') as AnnotateCommand).note,
      'Ha hecho una falta en la rotonda',
    );
    expect((parse('falta') as AnnotateCommand).note, isNull);
    expect(noteOf('anota una falta, frenada tarde'), 'Frenada tarde');
  });

  test('distingue preguntar las faltas, terminar y pedir ayuda', () {
    expect(parse('¿Cuántas faltas llevo?'), isA<CountFaultsCommand>());
    expect(parse('terminar la clase'), isA<FinishLessonCommand>());
    expect(parse('ayuda'), isA<HelpCommand>());
    expect(parse('¿qué puedo decir?'), isA<HelpCommand>());
  });

  test('reservar: día de la semana, mañana y hora en número o en palabra', () {
    final thursday = parse('Reservar el jueves a las diez') as BookCommand;
    expect(thursday.day, DateTime(2026, 11, 12));
    expect(thursday.hour, 10);

    final tomorrow = parse('reserva mañana a las 9') as BookCommand;
    expect(tomorrow.day, DateTime(2026, 11, 11));
    expect(tomorrow.hour, 9);

    // Si hoy es martes, "el martes" es el de la semana que viene.
    expect((parse('reservar el martes') as BookCommand).day, DateTime(2026, 11, 17));

    final afternoon = parse('reservar el viernes a las cinco de la tarde') as BookCommand;
    expect(afternoon.day, DateTime(2026, 11, 13));
    expect(afternoon.hour, 17);

    // "por la mañana" no es "mañana".
    expect((parse('reservar el lunes por la mañana') as BookCommand).day, DateTime(2026, 11, 16));

    final dayOfMonth = parse('reservar el día 20 a las 12') as BookCommand;
    expect(dayOfMonth.day, DateTime(2026, 11, 20));
    expect(dayOfMonth.hour, 12);

    final bare = parse('quiero reservar una clase') as BookCommand;
    expect(bare.day, isNull);
    expect(bare.hour, isNull);
  });

  test('abre pantallas por su nombre', () {
    VoiceTarget target(String t) => (parse(t) as OpenCommand).target;
    expect(target('abre el historial'), VoiceTarget.history);
    expect(target('mapa de progreso'), VoiceTarget.progress);
    expect(target('mis avisos'), VoiceTarget.notices);
    expect(target('ajustes de accesibilidad'), VoiceTarget.settings);
    expect(target('mi agenda'), VoiceTarget.agenda);
    expect(target('iniciar clase'), VoiceTarget.startLesson);
  });

  test('lo que no entiende lo devuelve tal cual', () {
    final unknown = parse('pon música') as UnknownCommand;
    expect(unknown.text, 'pon música');
    expect(parse(''), isA<UnknownCommand>());
  });
}
