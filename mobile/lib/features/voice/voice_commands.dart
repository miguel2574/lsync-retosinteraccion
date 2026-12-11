import '../../core/dates.dart';
import '../lessons/models.dart';

/// Lo que la persona ha pedido por voz, ya interpretado.
sealed class VoiceCommand {
  const VoiceCommand();
}

/// "Falta, no ha mirado el retrovisor" o "comentario, buena incorporación".
class AnnotateCommand extends VoiceCommand {
  const AnnotateCommand(this.kind, [this.topic, this.note]);
  final EventKind kind;
  final String? topic;

  /// Lo que se ha dicho después de "falta" o "comentario", tal cual (se guarda en la clase).
  final String? note;
}

/// "Terminar la clase".
class FinishLessonCommand extends VoiceCommand {
  const FinishLessonCommand();
}

/// "¿Cuántas faltas llevo?"
class CountFaultsCommand extends VoiceCommand {
  const CountFaultsCommand();
}

/// "Reservar el jueves a las diez". El día y la hora pueden faltar.
class BookCommand extends VoiceCommand {
  const BookCommand({this.day, this.hour});
  final DateTime? day;
  final int? hour;
}

enum VoiceTarget { book, history, progress, notices, settings, agenda, startLesson }

/// "Abre el historial", "mapa de progreso"...
class OpenCommand extends VoiceCommand {
  const OpenCommand(this.target);
  final VoiceTarget target;
}

/// "Ayuda" o "¿qué puedo decir?".
class HelpCommand extends VoiceCommand {
  const HelpCommand();
}

/// No se ha entendido.
class UnknownCommand extends VoiceCommand {
  const UnknownCommand(this.text);
  final String text;
}

/// Interpreta una frase dicha en español. [now] sirve para resolver "mañana" o "el jueves".
VoiceCommand parseCommand(String raw, {required DateTime now}) {
  final t = normalize(raw);
  bool has(String word) => RegExp('\\b$word').hasMatch(t);

  if (t.isEmpty) return UnknownCommand(raw);
  if (has('ayuda') || t.contains('que puedo decir')) return const HelpCommand();
  if (has('cuantas')) return const CountFaultsCommand();
  if (has('termina') || has('acaba') || has('finaliza')) return const FinishLessonCommand();
  if (has('reserv') || has('pedir clase') || has('coger clase')) {
    return BookCommand(day: _day(t, now), hour: _hour(t));
  }
  if (has('falta') || has('comentario') || has('nota')) {
    final kind = has('falta') ? EventKind.fault : EventKind.comment;
    var note = noteOf(raw);
    // "Falta, rotonda": la palabra ya va como tema, no hace falta repetirla en la nota.
    if (note != null && note.split(' ').length <= 2 && _topic(normalize(note)) != null) {
      note = null;
    }
    return AnnotateCommand(kind, _topic(t), note);
  }
  if (has('inicia') || has('empeza') || has('comenza') || has('empieza') || has('comienza')) {
    return const OpenCommand(VoiceTarget.startLesson);
  }
  if (has('historial')) return const OpenCommand(VoiceTarget.history);
  if (has('mapa') || has('progreso')) return const OpenCommand(VoiceTarget.progress);
  if (has('aviso') || has('notificacion')) return const OpenCommand(VoiceTarget.notices);
  if (has('ajuste') || has('accesibilidad') || has('configuracion')) {
    return const OpenCommand(VoiceTarget.settings);
  }
  if (has('agenda') || t.contains('proximas clases')) return const OpenCommand(VoiceTarget.agenda);
  if (has('calendario') || t.contains('clases futuras')) return const OpenCommand(VoiceTarget.book);
  return UnknownCommand(raw);
}

/// Minúsculas, sin tildes ni signos: "¡Falta, Rotonda!" -> "falta rotonda".
String normalize(String s) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  final lower = s.toLowerCase();
  final buffer = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    buffer.write(i >= 0 ? to[i] : ch);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9: ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// La explicación que acompaña a una anotación dictada: "Falta, se ha saltado el ceda" ->
/// "Se ha saltado el ceda". Si la frase no empieza por "falta" o "comentario" ("ha hecho
/// una falta en la rotonda"), se guarda entera. `null` si solo se ha dicho la palabra.
String? noteOf(String raw) {
  final m = RegExp(
    r'^\s*(?:anota(?:r)?\s+)?(?:una?\s+)?(?:falta|comentario|nota)(?![a-záéíóúñ])[\s,.:;-]*(.*)$',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(raw);
  final rest = (m == null ? raw : m.group(1)!).trim().replaceAll(RegExp(r'[.!?]+$'), '');
  if (rest.isEmpty) return null;
  return rest[0].toUpperCase() + rest.substring(1);
}

const _topicWords = {
  'retrovisor': 'Retrovisores',
  'espejo': 'Retrovisores',
  'rotonda': 'Rotondas',
  'glorieta': 'Rotondas',
  'fren': 'Frenado',
  'velocidad': 'Velocidad',
  'rapido': 'Velocidad',
  'intermitente': 'Intermitentes',
  'senal': 'Señales',
  'stop': 'Señales',
  'ceda': 'Señales',
  'incorpora': 'Incorporación',
};

String? _topic(String t) {
  for (final MapEntry(:key, :value) in _topicWords.entries) {
    if (RegExp('\\b$key').hasMatch(t)) return value;
  }
  return null;
}

const _weekdays = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];

DateTime? _day(String t, DateTime now) {
  final today = dateOnly(now);
  if (t.contains('pasado manana')) return today.add(const Duration(days: 2));
  // "mañana" es el día siguiente salvo en "por la mañana" / "de la mañana".
  if (RegExp(r'(^| )manana').hasMatch(t.replaceAll(RegExp(r'(la|por la) manana'), ''))) {
    return today.add(const Duration(days: 1));
  }
  if (RegExp(r'\bhoy\b').hasMatch(t)) return today;
  for (var i = 0; i < _weekdays.length; i++) {
    if (t.contains(_weekdays[i])) {
      // El próximo día de la semana con ese nombre (si es hoy, el de la semana que viene).
      var ahead = (i + 1 - now.weekday) % 7;
      if (ahead == 0) ahead = 7;
      return today.add(Duration(days: ahead));
    }
  }
  // "el día 15": de este mes o, si ya ha pasado, del siguiente.
  final m = RegExp(r'\bdia (\d{1,2})\b').firstMatch(t);
  if (m != null) {
    final d = int.parse(m.group(1)!);
    var day = DateTime(today.year, today.month, d);
    if (day.isBefore(today)) day = DateTime(today.year, today.month + 1, d);
    return day;
  }
  return null;
}

const _numbers = {
  'una': 1,
  'uno': 1,
  'dos': 2,
  'tres': 3,
  'cuatro': 4,
  'cinco': 5,
  'seis': 6,
  'siete': 7,
  'ocho': 8,
  'nueve': 9,
  'diez': 10,
  'once': 11,
  'doce': 12,
};

int? _hour(String t) {
  final m =
      RegExp(r'\b(?:a las|a la|las) (\d{1,2})(?::\d{2})?\b').firstMatch(t) ??
      RegExp(r'\b(\d{1,2}):\d{2}\b').firstMatch(t);
  int? hour = m == null ? null : int.parse(m.group(1)!);
  if (hour == null) {
    final w = RegExp(r'\b(?:a las|a la|las) ([a-z]+)\b').firstMatch(t);
    hour = w == null ? null : _numbers[w.group(1)];
  }
  if (hour == null) return null;
  if (hour < 12 && (t.contains('tarde') || t.contains('noche'))) hour += 12;
  return hour > 23 ? null : hour;
}
