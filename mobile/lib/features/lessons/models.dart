import 'package:latlong2/latlong.dart';

enum EventKind { fault, comment }

/// Temas con los que el profesor puede etiquetar una falta o un comentario con un toque.
const lessonTopics = [
  'Retrovisores',
  'Rotondas',
  'Frenado',
  'Velocidad',
  'Intermitentes',
  'Señales',
  'Incorporación',
];

/// Falta o comentario anotado por el profesor durante la clase.
class LessonEvent {
  const LessonEvent({required this.kind, required this.at, this.topic, this.note, this.where});

  final EventKind kind;

  /// Tiempo de clase en el que se anotó.
  final Duration at;

  /// Tema elegido con un toque ("Rotondas"), si lo hay.
  final String? topic;

  /// Explicación del profesor, dictada por voz.
  final String? note;

  /// Dónde estaba el coche al anotarla, para verla en el mapa del resumen.
  final LatLng? where;

  String get label => kind == EventKind.fault ? 'Falta' : 'Comentario';

  LessonEvent withTopic(String? topic) =>
      LessonEvent(kind: kind, at: at, topic: topic, note: note, where: where);

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'at': at.inSeconds,
    'topic': topic,
    'note': note,
    'where': where == null ? null : [where!.latitude, where!.longitude],
  };

  factory LessonEvent.fromJson(Map<String, Object?> j) => LessonEvent(
    kind: EventKind.values.byName(j['kind']! as String),
    at: Duration(seconds: j['at']! as int),
    topic: j['topic'] as String?,
    note: j['note'] as String?,
    where: _latLng(j['where']),
  );
}

/// Resumen de una clase terminada.
class LessonResult {
  const LessonResult({
    required this.duration,
    required this.km,
    required this.events,
    this.harshBrakes = 0,
    this.track = const [],
  });

  final Duration duration;
  final double km;
  final List<LessonEvent> events;

  /// Frenazos o acelerones bruscos detectados por el móvil.
  final int harshBrakes;

  /// Recorrido de la clase (vacío en las clases de demo del historial).
  final List<LatLng> track;

  int get faults => events.where((e) => e.kind == EventKind.fault).length;
  int get comments => events.where((e) => e.kind == EventKind.comment).length;

  double get averageSpeed => duration.inSeconds == 0 ? 0 : km / (duration.inSeconds / 3600);

  Map<String, Object?> toJson() => {
    'duration': duration.inSeconds,
    'km': km,
    'events': [for (final e in events) e.toJson()],
    'harshBrakes': harshBrakes,
    'track': [
      for (final p in track) [p.latitude, p.longitude],
    ],
  };

  factory LessonResult.fromJson(Map<String, Object?> j) => LessonResult(
    duration: Duration(seconds: j['duration']! as int),
    km: (j['km']! as num).toDouble(),
    events: [
      for (final e in j['events']! as List)
        LessonEvent.fromJson((e as Map).cast<String, Object?>()),
    ],
    harshBrakes: j['harshBrakes'] as int? ?? 0,
    track: [for (final p in (j['track'] as List?) ?? const []) _latLng(p)!],
  );
}

/// "12:34"
String formatElapsed(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

LatLng? _latLng(Object? json) {
  if (json is! List || json.length != 2) return null;
  return LatLng((json[0] as num).toDouble(), (json[1] as num).toDouble());
}
