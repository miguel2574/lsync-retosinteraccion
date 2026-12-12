import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/format.dart';
import '../../core/gamepad.dart';
import '../../core/layout.dart';
import '../../core/map.dart';
import '../../core/speaker.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../demo/demo_route.dart';
import '../accessibility/accessibility_settings.dart';
import '../bookings/bookings_provider.dart';
import '../bookings/models.dart';
import '../context/context_settings.dart';
import '../voice/voice_commands.dart';
import '../voice/voice_sheet.dart';
import 'drive_source.dart';
import 'lesson_summary_screen.dart';
import 'models.dart';

/// Pantalla 10: clase en curso. Posición, velocidad, distancia y frenazos salen de una
/// [DriveSource]: el GPS y el acelerómetro del móvil o, para enseñarla sin conducir, el
/// recorrido de demo.
class ActiveLessonScreen extends ConsumerStatefulWidget {
  const ActiveLessonScreen({super.key, required this.booking, this.realGps = false});

  final Booking booking;

  /// Usar los sensores del móvil en vez del recorrido de demo.
  final bool realGps;

  @override
  ConsumerState<ActiveLessonScreen> createState() => _ActiveLessonScreenState();
}

class _ActiveLessonScreenState extends ConsumerState<ActiveLessonScreen> {
  final _mapController = MapController();
  late final DriveSource _drive;
  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _timer;
  Timer? _debounce;
  bool _debouncing = false;
  Duration _elapsed = Duration.zero;
  double _km = 0;
  double _speed = 0;
  double? _accuracy;
  LatLng? _position;

  /// Puntos por los que ha pasado el coche (con GPS real, el recorrido de verdad).
  final _track = <LatLng>[];
  int _harshBrakes = 0;
  final _events = <LessonEvent>[];
  String _notice = '';
  String? _driveError;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed += const Duration(seconds: 1));
    });
    _drive = ref.read(driveSourceProvider)(real: widget.realGps);
    _subscriptions
      ..add(_drive.samples.listen(_onSample))
      ..add(_drive.harshBrakes.listen((_) => _onHarshBrake()));
    unawaited(
      _drive.start().then((error) {
        if (error != null && mounted) setState(() => _driveError = error);
      }),
    );
    // La pantalla no se apaga durante la clase (el GPS deja de leer con ella apagada).
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    HardwareKeyboard.instance.addHandler(_onKey);
    addGamepadHandler(_onGamepad);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    removeGamepadHandler(_onGamepad);
    for (final s in _subscriptions) {
      s.cancel();
    }
    _drive.dispose();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    _timer?.cancel();
    _debounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _onSample(DriveSample sample) {
    if (!mounted) return;
    setState(() {
      _speed = sample.speedKmh;
      _km = sample.km;
      _accuracy = sample.accuracyM;
      _position = sample.position;
      if (_track.isEmpty || _track.last != sample.position) _track.add(sample.position);
    });
    if (!ref.read(accessibilityProvider).motorMode) {
      _mapController.move(sample.position, 16);
    }
  }

  void _onHarshBrake() {
    if (!mounted) return;
    setState(() {
      _harshBrakes++;
      _notice = 'Frenazo brusco detectado a las ${formatElapsed(_elapsed)}';
    });
  }

  /// El coche está en marcha (por encima de 5 km/h).
  bool get _moving => _speed >= 5;

  /// Modo conducción (reto 10): en marcha y con la adaptación activada.
  bool get _driving => _moving && ref.read(contextSettingsProvider).adaptToDriving;

  /// Botón físico en modo motricidad: bajar volumen o play/pausa anota falta y subir
  /// volumen, comentario. Con el diálogo de terminar abierto la pantalla no es la actual
  /// y las teclas no hacen nada.
  bool _onKey(KeyEvent event) {
    if (!ref.read(accessibilityProvider).motorMode) return false;
    if (event is! KeyDownEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.audioVolumeDown || key == LogicalKeyboardKey.mediaPlayPause) {
      _add(EventKind.fault);
      return true;
    }
    if (key == LogicalKeyboardKey.audioVolumeUp) {
      _add(EventKind.comment);
      return true;
    }
    return false;
  }

  /// Mando de juego en el volante (reto 14): A falta (el botón que queda bajo el pulgar),
  /// X comentario, Y hablar, LB / RB cambian el tema de la última anotación y Menú termina
  /// (con su confirmación). Con un diálogo u hoja abiertos, los botones son suyos.
  bool _onGamepad(LogicalKeyboardKey button) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    switch (button) {
      case LogicalKeyboardKey.gameButtonA:
        _add(EventKind.fault);
      case LogicalKeyboardKey.gameButtonX:
        _add(EventKind.comment);
      case LogicalKeyboardKey.gameButtonY:
        unawaited(_voice());
      case LogicalKeyboardKey.gameButtonLeft1:
        _cycleTopic(-1);
      case LogicalKeyboardKey.gameButtonRight1:
        _cycleTopic(1);
      case LogicalKeyboardKey.gameButtonStart:
        unawaited(_finish());
      default:
        return false;
    }
    return true;
  }

  /// Cambia el tema de la última anotación al anterior o al siguiente de la lista.
  void _cycleTopic(int step) {
    if (_events.isEmpty) return;
    final n = lessonTopics.length;
    final i = lessonTopics.indexOf(_events.last.topic ?? '');
    final topic = lessonTopics[i < 0 ? (step > 0 ? 0 : n - 1) : (i + step) % n];
    setState(() {
      _events[_events.length - 1] = _events.last.withTopic(topic);
      _notice = _noticeFor(_events.last);
    });
    unawaited(HapticFeedback.selectionClick());
    if (ref.read(accessibilityProvider).spokenReplies) {
      unawaited(ref.read(speakerProvider).speak(topic));
    }
  }

  String _noticeFor(LessonEvent e) {
    final what = e.kind == EventKind.fault ? 'Falta anotada' : 'Comentario anotado';
    final topic = e.topic == null ? '' : ' · ${e.topic}';
    final note = e.note == null ? '' : '\n«${e.note}»';
    return '$what a las ${formatElapsed(e.at)}$topic$note';
  }

  void _add(EventKind kind, {String? topic, String? note}) {
    final motorMode = ref.read(accessibilityProvider).motorMode;
    // Antirrebote del modo motricidad: evita faltas dobles por temblor, vengan de un toque
    // o de una tecla. Sin vibración ni voz si se ignora.
    if (motorMode) {
      if (_debouncing) return;
      _debouncing = true;
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 1), () => _debouncing = false);
    }
    final event = LessonEvent(kind: kind, at: _elapsed, topic: topic, note: note, where: _position);
    setState(() {
      _events.add(event);
      _notice = _noticeFor(event);
    });
    final isFault = kind == EventKind.fault;
    unawaited(isFault ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact());
    // En marcha la confirmación es siempre por voz: el profesor no puede mirar la pantalla.
    if (ref.read(accessibilityProvider).spokenReplies || _driving) {
      final faults = _events.where((e) => e.kind == EventKind.fault).length;
      final about = topic == null ? '' : ': $topic';
      final text = isFault
          ? 'Falta anotada$about. Llevas $faults ${faults == 1 ? 'falta' : 'faltas'}.'
          : 'Comentario anotado$about.';
      unawaited(ref.read(speakerProvider).speak(text));
    }
  }

  /// Hablar durante la clase: anotar con su tema, preguntar las faltas o terminar.
  /// Terminar sigue pidiendo confirmación, igual que con el botón.
  Future<void> _voice() async {
    final command = await showVoiceSheet(
      context,
      examples: const ['Falta, rotonda', 'Comentario, frenado', '¿Cuántas faltas llevo?'],
    );
    if (command == null || !mounted) return;
    switch (command) {
      case AnnotateCommand(:final kind, :final topic, :final note):
        _add(kind, topic: topic, note: note);
      case FinishLessonCommand():
        unawaited(_finish());
      case CountFaultsCommand():
        final faults = _events.where((e) => e.kind == EventKind.fault).length;
        final answer = faults == 0
            ? 'Todavía no hay faltas.'
            : 'Llevas $faults ${faults == 1 ? 'falta' : 'faltas'}.';
        setState(() => _notice = answer);
        // Es una pregunta: se contesta en voz alta aunque las respuestas habladas estén apagadas.
        unawaited(ref.read(speakerProvider).speak(answer));
      default:
        const answer = 'En la clase puedes decir falta, comentario o terminar.';
        setState(() => _notice = answer);
        unawaited(ref.read(speakerProvider).speak(answer));
    }
  }

  /// Pone (o quita, si ya lo tenía) un tema a la última anotación.
  void _tagLast(String topic) {
    if (_events.isEmpty) return;
    final last = _events.last;
    setState(() {
      _events[_events.length - 1] = last.withTopic(last.topic == topic ? null : topic);
      _notice = _noticeFor(_events.last);
    });
    unawaited(HapticFeedback.selectionClick());
  }

  Future<void> _finish() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Terminar la clase?'),
        content: const Text(
          'Se dejará de grabar. El alumno podrá revisar el recorrido, sus faltas y los '
          'comentarios en su historial.',
        ),
        actions: [
          // Seguir tiene el foco: con el mando, A no termina la clase sin querer.
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    if (end != true || !mounted) return;
    _timer?.cancel();
    final result = LessonResult(
      duration: _elapsed,
      km: _km,
      events: List.of(_events),
      harshBrakes: _harshBrakes,
      track: List.of(_track),
    );
    ref.read(bookingsProvider.notifier).complete(widget.booking.id, result);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LessonSummaryScreen(booking: widget.booking, result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = LsTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final faults = _events.where((e) => e.kind == EventKind.fault).length;
    final motorMode = ref.watch(accessibilityProvider).motorMode;
    final adapt = ref.watch(contextSettingsProvider).adaptToDriving;
    final driving = adapt && _moving;
    final current = _position;
    final done = _track;
    final real = _drive.real;
    // Con GPS real: el error si no se puede usar, "Buscando" hasta la primera lectura y
    // después la precisión.
    final gpsLabel = !real
        ? 'GPS simulado (demo)'
        : _driveError ??
              (_accuracy == null ? 'Buscando GPS…' : 'GPS del móvil · ±${_accuracy!.round()} m');
    final gpsColor = _driveError != null ? scheme.error : scheme.primary;
    final speed = _speed.round();
    // Sobre el mapa, las superficies van casi opacas para que se lean sobre cualquier tesela.
    // Tablet: el panel de anotación es más ancho y los botones, más altos.
    final wide = windowClassOf(context) == WindowClass.expanded && !isShortScreen(context);
    final panelColor = tokens.cardOpaque.withValues(alpha: motorMode ? 1 : 0.94);
    final panelShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radius),
      side: BorderSide(color: tokens.hairline),
    );

    final header = Material(
      color: panelColor,
      shape: panelShape,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Clase con ${widget.booking.student}',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    _driveError != null || (real && _accuracy == null)
                        ? Icons.gps_not_fixed
                        : Icons.gps_fixed,
                    size: 16,
                    color: gpsColor,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    gpsLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: gpsColor),
                  ),
                ),
                if (adapt)
                  StatusChip(
                    label: driving ? 'En marcha' : 'Parado',
                    icon: driving ? Icons.directions_car : Icons.local_parking,
                    color: driving ? scheme.primary : scheme.tertiary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Velocidad: $speed km/h',
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$speed',
                        style: text.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text('km/h', style: text.titleSmall),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatValue(label: 'Tiempo', value: formatElapsed(_elapsed), center: true),
                ),
                Expanded(
                  child: StatValue(label: 'Distancia', value: formatKm(_km), center: true),
                ),
                Expanded(
                  child: StatValue(label: 'Faltas', value: '$faults', center: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    // En modo motricidad la ayuda la da la fila del botón físico.
    final Widget? noticeLine = _notice.isEmpty && motorMode
        ? null
        : Semantics(
            liveRegion: true,
            child: _notice.isEmpty
                ? Text(
                    'Pulsa Comentario o Falta para anotar.',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  )
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        _notice,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
          );

    // Icono encima del texto: el botón es la mitad del ancho y así la palabra cabe entera.
    Widget annotateButton({
      required bool big,
      required String label,
      required IconData icon,
      required Color background,
      required Color foreground,
      required String hint,
      required VoidCallback onPressed,
    }) => Semantics(
      hint: motorMode ? hint : null,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          textStyle: big ? text.headlineSmall : text.titleMedium,
          minimumSize: Size(64, tokens.primaryActionHeight * (wide ? 1.6 : 1)),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        onPressed: onPressed,
        // Si el botón es bajo (en horizontal y con texto grande), el icono y la palabra se
        // encogen juntos en vez de cortarse.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: big ? 48 : 26),
              SizedBox(height: big ? 8 : 4),
              Text(label, maxLines: 1, overflow: TextOverflow.visible, softWrap: false),
            ],
          ),
        ),
      ),
    );

    Widget commentButton({required bool big}) => annotateButton(
      big: big,
      label: 'Comentario',
      icon: Icons.chat_bubble_outline,
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
      hint: 'También con subir el volumen',
      onPressed: () => _add(EventKind.comment),
    );

    Widget faultButton({required bool big}) => annotateButton(
      big: big,
      label: 'Falta',
      icon: Icons.warning_amber_rounded,
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
      hint: 'También con bajar el volumen',
      onPressed: () => _add(EventKind.fault),
    );

    final finishButton = SizedBox(
      height: tokens.controlHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.tonalIcon(
            icon: const Icon(Icons.mic_none),
            label: const Text('Hablar'),
            onPressed: _voice,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.ink,
                foregroundColor: tokens.onInk,
              ),
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Terminar clase'),
              onPressed: _finish,
            ),
          ),
        ],
      ),
    );

    // Temas de un toque para la última anotación: reconocer es más rápido que dictar.
    // En modo motricidad no se ofrecen (son objetivos pequeños y obligan a mirar).
    final topics = _events.isEmpty || motorMode || driving
        ? null
        : SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final t in lessonTopics)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t),
                      showCheckmark: true,
                      color: WidgetStateProperty.resolveWith(
                        (states) =>
                            states.contains(WidgetState.selected) ? scheme.primaryContainer : null,
                      ),
                      checkmarkColor: scheme.onPrimaryContainer,
                      side: BorderSide(
                        color: _events.last.topic == t ? scheme.primary : tokens.hairline,
                      ),
                      selected: _events.last.topic == t,
                      onSelected: (_) => _tagLast(t),
                    ),
                  ),
              ],
            ),
          );

    final panel = Material(
      color: panelColor,
      shape: panelShape,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (noticeLine != null) ...[noticeLine, const SizedBox(height: 12)],
            if (topics != null) ...[topics, const SizedBox(height: 12)],
            if (!motorMode) ...[
              Row(
                children: [
                  Expanded(child: commentButton(big: driving)),
                  const SizedBox(width: 12),
                  Expanded(child: faultButton(big: driving)),
                ],
              ),
              const SizedBox(height: 12),
            ],
            finishButton,
            if (ref.watch(gamepadSeenProvider)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(Icons.sports_esports_outlined, color: scheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mando: A falta · X comentario · Y hablar · LB/RB tema · Menú terminar',
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
            if (motorMode) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(Icons.settings_remote_outlined, color: scheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Botón físico: volumen − falta · volumen + comentario',
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return PopScope(
      // Salir con el botón Atrás no puede perder la clase: pregunta igual que Terminar.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        body: Stack(
          children: [
            if (!motorMode)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: LsMap(
                    key: const Key('route'),
                    mapController: _mapController,
                    initialCenter: current ?? (real ? albaceteCenter : demoRoute.first),
                    initialZoom: 16,
                    interactive: false,
                    children: [
                      PolylineLayer(
                        polylines: [
                          // En la demo se ve la vuelta entera; con GPS real, solo lo recorrido.
                          if (!real)
                            Polyline(
                              points: demoRoute,
                              color: scheme.primary.withValues(alpha: 0.3),
                              strokeWidth: 5,
                            ),
                          if (done.length > 1)
                            Polyline(
                              points: done,
                              color: scheme.primary,
                              strokeWidth: 6,
                              borderColor: Colors.white,
                              borderStrokeWidth: 2,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          if (current != null)
                            Marker(
                              point: current,
                              width: 22,
                              height: 22,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 4),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: isLandscape(context)
                    // En horizontal (soporte del salpicadero, tablet): datos y mapa a la
                    // izquierda y los controles en una columna a la derecha, al alcance.
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // En tablet los datos no se estiran de lado a lado.
                                Align(
                                  alignment: Alignment.topLeft,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 560),
                                    child: header,
                                  ),
                                ),
                                if (motorMode) ...[
                                  const SizedBox(height: 12),
                                  Expanded(
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(child: commentButton(big: true)),
                                        const SizedBox(width: 16),
                                        Expanded(child: faultButton(big: true)),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: wide ? 420 : 340,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [Flexible(child: SingleChildScrollView(child: panel))],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          const SizedBox(height: 12),
                          if (motorMode)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: commentButton(big: true)),
                                  const SizedBox(height: 16),
                                  Expanded(child: faultButton(big: true)),
                                ],
                              ),
                            )
                          else
                            const Spacer(),
                          const SizedBox(height: 12),
                          panel,
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
