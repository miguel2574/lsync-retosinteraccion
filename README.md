# LSync

App móvil de autoescuela para **alumnos y profesores**, desarrollada para la asignatura
Interacción Persona-Ordenador I (UCLM). El alumno reserva sus clases prácticas y revisa cómo le
fueron; el profesor lleva la clase dentro del coche, con una interfaz pensada para usarse casi
sin mirar.

Esta versión implementa cuatro retos de **El Ordenador y la Interacción**:

| Reto | Qué resuelve en LSync |
|------|------------------------|
| **12 · Acceso por voz** | Se habla con la app: reservar una clase, abrir pantallas o anotar una falta con su explicación durante la clase, y la app contesta en voz alta |
| **14 · Dispositivos de entrada alternativos** | Toda la app se maneja con un mando de Xbox (o el Xbox Adaptive Controller), y en la clase el mando va en el volante |
| **10 · Interacción dependiente del contexto** | En marcha la clase se simplifica y confirma por voz; parado vuelve todo; con poca luz la app pasa a modo noche |
| **15 · Interfaces escalables** | Móvil en vertical, móvil tumbado en el soporte del coche y tablet, sin estirar ni cortar nada |

La clase usa los **sensores reales** del móvil: GPS (posición, velocidad, distancia y recorrido)
y acelerómetro (frenazos bruscos). Las reservas y las clases grabadas se guardan en el móvil.

Sobre esta base siguen los tres retos de **La Persona**: personalización (10), limitaciones
físicas (7) y daltonismo (1), resumidos [más abajo](#retos-de-la-persona).

## Descargar

El APK está en la última [release](../../releases/latest): descarga `lsync.apk` en un móvil
Android e instálalo (hay que permitir instalar apps de orígenes desconocidos).

| Usuario | Rol | Contraseña |
|---------|-----|------------|
| `maikol` | Alumno | `demo` |
| `pepe` | Profesor | `demo` |

Los datos de partida son de demo (no hay servidor) y sus fechas son relativas al día en que se
abre la app por primera vez. Para volver a empezar: *Ajustes → Cuenta → Restablecer los datos de
demo*.

## Qué se puede hacer

**Alumno**
- Ver su próxima clase y cuántas le quedan en el bono.
- **Clases futuras:** calendario del mes con los días libres, reservados y realizados; elegir día
  y hora y confirmar la reserva (también diciendo «reservar el jueves a las cinco»).
- **Historial:** cada clase con sus km, faltas y comentarios; al tocarla se abre su **resumen**
  (distancia, velocidad media, frenazos bruscos, mapa del recorrido y cada falta o comentario con
  su hora, tema y nota).
- **Mapa de progreso:** mapa real de Albacete dividido en 19 zonas según lo practicado en cada una.
- **Avisos** y **Ajustes y accesibilidad** desde la barra inferior.

**Profesor**
- Aviso de la clase de hoy y su agenda en **Mis próximas clases**.
- **Iniciar clase:** elegir GPS real o Demo y «Comenzar clase» o «El alumno no ha venido». En la
  clase: mapa, velocidad, tiempo, distancia y faltas; **Comentario**, **Falta**, temas de un toque,
  **Hablar** y **Terminar clase** con confirmación. Al terminar se abre el resumen y la clase pasa al
  historial del alumno.
- **Historial** y **Progreso de alumnos**.

## Los cuatro retos

### Reto 12 · Acceso por voz

**Problema.** En el coche el profesor no puede escribir ni elegir en listas: tiene las manos y
la vista ocupadas. Y para cualquiera, decir «reservar el jueves a las diez» es más rápido que
buscar el día y la hora en el calendario.

**Solución.**
- **Voz a texto** con el reconocedor de Android (`speech_to_text`) y un intérprete de órdenes en
  español que entiende frases naturales:
  - Alumno: «reservar el jueves a las diez», «reserva mañana a las cinco de la tarde», «abre el
    historial», «mapa de progreso».
  - Profesor, en la clase: «falta, no ha mirado el retrovisor», «comentario, buena
    incorporación», «¿cuántas faltas llevo?», «terminar la clase».
- Lo que se dice después de «falta» o «comentario» se **guarda como nota** de esa anotación y
  sale en el resumen; el tema (rotondas, frenado…) se reconoce solo.
- **Texto a voz** (`flutter_tts`) para responder: «Falta anotada: Retrovisores. Llevas 2 faltas».
- La hoja «Te escucho…» enseña en directo lo que oye; si no lo entiende lo dice, propone frases
  que funcionan y deja repetir. Lo que tiene consecuencias (reservar, terminar la clase) acaba
  en su diálogo de confirmación de siempre.

**Código.** `lib/core/listener.dart`, `lib/features/voice/`.

### Reto 14 · Dispositivos de entrada alternativos: mando de juego

**Problema.** No todo el mundo puede tocar la pantalla con precisión, y el profesor no debería
soltar el volante para anotar.

**Solución.** Un mando de Xbox por Bluetooth (o el **Xbox Adaptive Controller**, pensado para
personas con movilidad reducida) controla toda la app:

| Botón | Fuera de la clase | En la clase |
|-------|-------------------|-------------|
| Cruceta / joystick | Moverse por la pantalla | — |
| A | Pulsar | Anotar falta |
| B | Volver atrás | — |
| X | — | Anotar comentario |
| Y | — | Hablar |
| LB / RB | Anterior / siguiente | Tema de la última anotación |
| Menú | — | Terminar (con «Seguir» enfocado) |

Un **marco grueso** señala siempre el elemento enfocado. Al pulsar el primer botón, la clase
enseña qué hace cada uno.

**Código.** `lib/core/gamepad.dart` (control global y marco de foco) y los botones propios de
`lib/features/lessons/active_lesson_screen.dart`.

### Reto 10 · Interacción dependiente del contexto

**Problema.** La app se comportaba igual con el coche parado que a 50 km/h, y de noche su
pantalla clara deslumbraba.

**Solución.**
- **Modo conducción** según la velocidad del GPS: en marcha, botones grandes, sin los temas de
  un toque y confirmación siempre por voz; parado (en un semáforo), vuelven los temas para
  etiquetar. La cabecera lo indica («En marcha» / «Parado»).
- **Modo noche** con el sensor de luz (`light`): por debajo de 10 lux la app se oscurece y el
  mapa se atenúa; por encima de 40 lux vuelve. Los dos umbrales evitan que parpadee.
- Los dos se pueden apagar en *Ajustes → Pantalla* y *Ajustes → Botones y motricidad*.

**Código.** `lib/features/context/`, `lib/core/theme.dart` (tema oscuro).

### Reto 15 · Interfaces escalables

**Problema.** En el coche el móvil va tumbado en un soporte, y en horizontal la app estiraba las
tarjetas, cortaba botones y escondía lo importante.

**Solución.** Tamaños de ventana de Material Design (compacto, mediano y expandido) y
orientación:
- **Clase en horizontal:** mapa y datos a la izquierda, controles a la derecha, al alcance.
- **Inicio, historial, avisos, agenda, progreso y resumen** pasan a dos columnas en horizontal o
  en tablet; en tablet vertical el contenido no pasa de 720 dp de ancho.
- Un test recorre todas las pantallas en horizontal con tres tamaños de texto y falla si algo
  se corta.

**Código.** `lib/core/layout.dart` (`windowClassOf`, `isLandscape`, `AdaptiveList`) y
`test/landscape_overflow_test.dart`.

### La clase con sensores reales

- **GPS** (`geolocator`): posición, velocidad, distancia (solo con precisión de 25 m o mejor) y
  el recorrido, que el resumen dibuja en un mapa con cada falta en su sitio.
- **Frenazos bruscos**: caída de velocidad del GPS de 3 m/s² o más, o pico del acelerómetro
  (`sensors_plus`) de 3,5 m/s² durante 0,4 s mientras el coche frena (así un bache no cuenta).
- La pantalla no se apaga durante la clase (`wakelock_plus`).
- Antes de empezar se elige **GPS real** o **Demo**, un recorrido simulado por el centro de
  Albacete para enseñar la clase sin conducir.

## Retos de La Persona

Son la base sobre la que se han construido los cuatro retos anteriores y siguen funcionando igual.

### Reto 10 · Personalización
*Ajustes y accesibilidad* tiene cuatro **perfiles rápidos** (Estándar, Baja visión, Motricidad y
Lectura fácil) y un **submenú por tipo de ajuste**: *Texto y lectura* (tamaño, negrita, lectura
fácil), *Pantalla* (alto contraste, reducir animaciones, cristal sólido, fondo liso, modo noche
automático), *Botones y motricidad* (tamaño de botones, modo motricidad, mando y modo conducción),
*Color* (tipo de visión del color) y *Voz* (respuestas habladas). Todo se aplica al instante y se
guarda.

**Código.** `lib/features/accessibility/` y `lib/core/theme.dart` (tokens `LsTokens` calculados a
partir de los ajustes).

### Reto 7 · Limitaciones físicas
- Botones **Compactos, Normales o Grandes**; ningún objetivo táctil baja de **48 dp**.
- **Modo motricidad** en la clase: sin mapa, dos botones gigantes, *Comentario* y *Falta*.
- **Botón físico:** bajar volumen o play/pausa = Falta, subir volumen = Comentario, con un
  **antirrebote de 1 s** contra pulsaciones dobles por temblor.
- Cada anotación **vibra** y puede **confirmarse por voz** («Falta anotada. Llevas 2 faltas.»).
- Salir de la clase pide confirmación.

**Código.** `lib/features/lessons/active_lesson_screen.dart`, `lib/core/speaker.dart` y los tamaños
de `LsTokens`.

### Reto 1 · Daltonismo
Cada estado se codifica a la vez con **color, trama, icono y texto**:
- **Calendario:** libre (liso, +), reservada (rayas, calendario) y realizada (puntos, ✓).
- **Mapa de progreso:** cuatro niveles con trama, borde e icono propios:

  | Nivel | Trama | Borde | Icono |
  |-------|-------|-------|-------|
  | Sin visitar | sin relleno | punteado | ? |
  | Poca práctica | puntos | discontinuo | ↗ |
  | Dominada | lisa | continuo | ✓ |
  | Muchas faltas | rejilla | doble | ⚠ |

  La leyenda es un **filtro** y lista en texto las zonas del nivel elegido.
- **Paletas:** estándar, protanopia, deuteranopia, tritanopia y escala de grises.

**Código.** `lib/core/palette.dart`, `lib/core/patterns.dart`, `lib/features/bookings/` y
`lib/features/progress/`.

## Cómo ejecutarla

No hace falta instalar Flutter: todo se ejecuta en Docker (imagen
`ghcr.io/cirruslabs/flutter:stable`). Los comandos se lanzan desde `mobile/`.

```bash
cd mobile

# APK (unos 5 minutos la primera vez)
MSYS_NO_PATHCONV=1 docker run --rm --memory 4g -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache -v lsync-gradle-cache:/root/.gradle ghcr.io/cirruslabs/flutter:stable bash -c "flutter pub get >/dev/null && flutter build apk --release --target-platform android-arm64"

# Tests
MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W):/work" -w /work -v lsync-pub-cache:/root/.pub-cache ghcr.io/cirruslabs/flutter:stable bash -c "flutter pub get >/dev/null && flutter test"
```

En Linux o macOS, cambia `$(pwd -W)` por `$(pwd)` y quita `MSYS_NO_PATHCONV=1`. Con Flutter
instalado basta con `flutter run`.

Tests de cada reto: `voice_commands_test.dart` y `voice_test.dart` (12), `gamepad_test.dart` (14),
`context_test.dart` (10), `layout_test.dart` y `landscape_overflow_test.dart` (15),
`harsh_brake_test.dart`, `drive_test.dart` y `persistence_test.dart` (sensores y guardado);
`accessibility_settings_test.dart`, `tap_targets_test.dart` y `color_settings_test.dart` (retos de La Persona).

## Referencias de implementación

- Voz: [speech_to_text](https://pub.dev/packages/speech_to_text),
  [flutter_tts](https://pub.dev/packages/flutter_tts).
- Mando: [Flutter: foco y teclado](https://docs.flutter.dev/ui/interactivity/focus),
  [Android: mandos de juego](https://developer.android.com/develop/ui/views/touch-and-input/game-controllers/controller-input),
  [Xbox Adaptive Controller](https://www.xbox.com/accessories/controllers/xbox-adaptive-controller).
- Contexto: [geolocator](https://pub.dev/packages/geolocator),
  [sensors_plus](https://pub.dev/packages/sensors_plus), [light](https://pub.dev/packages/light),
  [NHTSA: distracción al volante](https://www.nhtsa.gov/risky-driving/distracted-driving).
- Escalable: [Material Design: tamaños de ventana](https://m3.material.io/foundations/layout/applying-layout/window-size-classes),
  [Flutter: diseño adaptable](https://docs.flutter.dev/ui/adaptive-responsive).

## Documentación

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): módulos, modelo de datos y decisiones de diseño.
- [mobile/README.md](mobile/README.md): estructura del código y detalles de compilación.

## Créditos

Mapas y recorridos: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright)
(ODbL), rutas de la demo calculadas con [OSRM](https://project-osrm.org/).
