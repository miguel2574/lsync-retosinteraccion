# Arquitectura — LSync

## Visión general
LSync es una app Flutter (solo Android) para autoescuelas con dos roles: **alumno** y
**profesor**. No tiene servidor: los usuarios, las zonas y los recorridos de ejemplo son datos de
demo; las reservas, las clases dadas y los ajustes se guardan en el propio móvil. Los mapas usan
teselas de OpenStreetMap.

Esta versión añade los retos de *El Ordenador y la Interacción* sobre la base anterior
(personalización, limitaciones físicas y daltonismo): **voz** (reto 12), **mando de Xbox**
(reto 14), **adaptación al contexto** (reto 10) y **diseño escalable** (reto 15). La clase en curso
usa además sensores reales: GPS, velocidad y acelerómetro.

| Capa | Tecnología | Uso |
|------|-----------|-----|
| App | Flutter 3 (Dart ^3.9) | Interfaz, solo Android |
| Estado | Riverpod 2 | Sesión, reservas, ajustes, zonas; los datos de demo se cambian sin tocar las pantallas |
| Persistencia | `shared_preferences` | Ajustes, reservas y clases dadas (JSON) |
| Mapas | `flutter_map` + `latlong2`, teselas de OpenStreetMap | Clase en curso y mapa de progreso |
| Voz (salida) | `flutter_tts` detrás de la interfaz `Speaker` | Confirmaciones habladas |
| Voz (entrada) | `speech_to_text` detrás de la interfaz `SpeechListener` | Órdenes habladas (reto 12) |
| Mando | `Shortcuts`/`Focus` de Flutter y `HardwareKeyboard` | Mando de Xbox por Bluetooth (reto 14) |
| Sensores | `geolocator`, `sensors_plus`, `light`, `wakelock_plus` | GPS y velocidad, frenazos, luz ambiente, pantalla encendida en clase |
| Vibración y teclas | `HapticFeedback`, `HardwareKeyboard` | Confirmación táctil y botón físico (reto 7), sin código nativo |
| Build y tests | Docker `ghcr.io/cirruslabs/flutter:stable` | No hace falta instalar Flutter |

## Estructura

```
mobile/lib/
  app.dart            MaterialApp: tema según los ajustes, escala de texto, negrita y animaciones
  core/               tema y tokens, paletas, tramas, mapa base, voz, formato, widgets comunes
  demo/               datos de demo: usuarios, reservas, avisos, zonas y recorridos
  features/
    auth/             inicio de sesión y sesión
    home/             inicio del alumno y del profesor
    bookings/         calendario, reserva, agenda del profesor, historial
    lessons/          antes de la clase, clase en curso, resumen
    notifications/    avisos
    progress/         mapa de progreso: zonas, geometría y leyenda
    accessibility/    ajustes: modelo, controlador, menú y submenús
    voice/            gramática de órdenes y hoja de escucha
    context/          sensor de luz y modo noche automático
mobile/test/          tests de widget y unitarios
mobile/tool/          capturas de pantalla y generador de recorridos
```

## Módulos

### core
- `theme.dart`: construye el `ThemeData` a partir de `AccessibilitySettings` y expone
  `LsTokens` (`LsTokens.of(context)`): alturas de control, radio, colores de tarjeta, tinta de la
  acción principal, paleta y si el fondo es liso. **Ninguna pantalla fija tamaños ni colores a
  mano**: todo sale de los tokens, así que un ajuste cambia toda la app a la vez.
- `palette.dart`: `LsPalette` con los colores de los estados del calendario y de las zonas, una
  por tipo de visión del color.
- `patterns.dart`: `FillPattern` (liso, rayas, puntos, rejilla), `paintPattern` y `PatternBox`;
  `foregroundOn` elige texto blanco o negro según el contraste WCAG.
- `map.dart`: `LsMap`, un `FlutterMap` con teselas de OpenStreetMap y atribución.
  `mapTileUrlProvider` se anula en los tests para no usar la red.
- `speaker.dart`: interfaz `Speaker` con `TtsSpeaker` (voz en español) y `RecordingSpeaker`
  (tests).
- `widgets.dart`: piezas comunes (baldosas de acción, chips de estado con icono, círculos con icono
  o inicial, banners, cifras con etiqueta). `format.dart`: «18,4 km», plurales, «En 3 días».
- `app_background.dart`: fondo ilustrado (manchas de color y una carretera) o liso.
- `listener.dart`: interfaz `SpeechListener` con `SttListener` (reconocedor de Android en español) y
  `FakeListener` (tests).
- `gamepad.dart`: `GamepadControl` envuelve toda la app; B vuelve atrás, LB/RB saltan entre
  elementos, la cruceta mueve el foco y A lo activa. Cada pantalla puede registrar su propio manejador
  (la clase en curso usa A, X, Y y Start). `_FocusRing` dibuja un anillo de 4 px alrededor del
  elemento con foco.
- `layout.dart`: clases de ventana de Material (compacta < 600 dp, media < 840 dp, expandida),
  `ReadableWidth` (ancho máximo de lectura de 720 dp) y `AdaptiveList`, que pasa de una columna a
  dos paneles o a una rejilla según el ancho.

### demo
- `demo_data.dart`: «Autoescuela Pepe», alumno `maikol`, profesor `pepe`, reservas relativas a la
  fecha actual, avisos de cada rol y `lessonResultOf`, que genera el resumen de las clases del
  historial.
- `demo_progress.dart`: 19 zonas hexagonales con sus clases y faltas, con el nombre del barrio de
  Albacete que hay en su centro, y los recorridos de tres clases.
- `demo_streets.dart` (**generado** por `tool/routes/fetch_routes.py`): recorridos por calles
  reales calculados con OSRM. `demo_route.dart` remuestrea la vuelta de la clase cada 20 m.

### accessibility (reto 10)
`AccessibilitySettings` (inmutable) guarda tamaño de texto, negrita, lectura fácil, alto contraste,
reducir animaciones, cristal sólido, fondo liso, respuestas habladas, tipo de visión del color,
tamaño de botones y modo motricidad. `AccessibilityController` (Notifier) lo carga y guarda en
`shared_preferences`. `AccessibilityProfile` define los perfiles rápidos, y `matching` reconoce si
los ajustes actuales coinciden con uno o son «Personalizado».
La pantalla principal tiene los perfiles y una tarjeta por submenú (Texto y lectura, Pantalla,
Botones y motricidad, Color, Voz) con el resumen de su valor; cada submenú es su propia pantalla.

### bookings
`bookingsProvider` guarda las reservas en `shared_preferences` (clave `bookings.v1`, JSON) y, si no
hay nada guardado o el JSON está dañado, parte de los datos de demo; «Restablecer los datos de demo»
los recupera. `slotsOn` calcula los huecos libres de un día.
`MonthCalendar` pinta el mes con el `DayStatus` de cada día (libre, reservada, realizada) y la
leyenda. Al terminar una clase, la reserva pasa a realizada con su `LessonResult`. El historial
abre el resumen de cada clase.

### lessons (reto 7)
- `pre_lesson_screen.dart`: dos botones grandes, «Comenzar clase» y «El alumno no ha venido».
- `active_lesson_screen.dart`: cabecera con la velocidad en grande, tiempo, distancia y faltas;
  mapa con el recorrido; panel inferior con Comentario, Falta, temas de un toque, Hablar y Terminar.
  Los datos llegan de un `DriveSource`: `DeviceDrive` (GPS real) o `SimulatedDrive` (demo). En
  marcha, la pantalla pasa a modo conducción (botones grandes, sin temas, confirmación hablada). En
  modo motricidad: sin mapa, dos botones gigantes, teclas de volumen y antirrebote.
- `drive_source.dart`: `DeviceDrive` lee `geolocator` cada segundo (solo suma distancia con una
  precisión ≤ 25 m) y el acelerómetro de `sensors_plus`; `SimulatedDrive` recorre la vuelta de demo.
- `harsh_brake_detector.dart`: detecta frenazos por la deceleración del GPS (≥ 3 m/s²) o por un pico
  del acelerómetro (≥ 3,5 m/s² durante 400 ms) mientras baja la velocidad, con 3 s de espera entre
  avisos.
- `lesson_summary_screen.dart`: cifras de la clase, mapa con el recorrido real y la posición de
  cada falta, y una tarjeta por falta o comentario.

### voice (reto 12)
- `voice_commands.dart`: `parseCommand` convierte la frase en una orden (`AnnotateCommand`,
  `FinishLessonCommand`, `CountFaultsCommand`, `BookCommand`, `OpenCommand`, `HelpCommand` o
  `UnknownCommand`). Normaliza tildes, reconoce temas por palabras clave («espejo» → Retrovisores),
  días («mañana», «el jueves», «día 14») y horas («a las cinco de la tarde»), y guarda como nota lo
  que se dicta tras «falta» o «comentario».
- `voice_sheet.dart`: hoja inferior con el texto parcial mientras se habla, ejemplos de órdenes,
  «No te he entendido» con opción de repetir y aviso si el reconocedor no está disponible.

### context (reto 10)
`ContextSettings` (modo noche automático, adaptar la clase a la marcha) se guarda en
`shared_preferences`. `nightModeProvider` lee el sensor de luz y activa el tema oscuro por debajo de
10 lux y lo quita por encima de 40 (histéresis para que no parpadee).

### progress (reto 1)
- `models.dart`: `Zone` (coordenadas axiales, clases, faltas) y `ZoneLevel`, que se deriva de las
  clases y las faltas.
- `zone_geo.dart`: hexágonos de 450 m sobre Albacete (axial ↔ lat/lon, `zoneAt`, encuadre).
- `zone_map.dart`: capa `CustomPaint` sobre `LsMap` con las zonas, su semántica para lectores de
  pantalla y los recorridos; `paintZoneShape` pinta una zona con su trama, su borde y su chapa con
  icono, y la leyenda usa la misma función para que coincidan.
- `progress_screen.dart`: resumen, leyenda que filtra, mapa y detalle de la zona tocada.

## Modelo de datos
- `AppUser` (id, nombre, rol).
- `Slot` (profesor, inicio, fin) y `Booking` (alumno, profesor, inicio, fin, estado, km, faltas,
  comentarios y, si se dio en la app, su `LessonResult`).
- `LessonEvent` (falta | comentario, momento, tema, nota, posición) y `LessonResult` (duración, km,
  eventos, frenazos bruscos, recorrido). Ambos se serializan a JSON con la reserva.
- `Notice` (título, texto, cuándo, icono, sin leer).
- `DayStatus` (libre | reservada | realizada), derivado de las reservas.
- `Zone` y `ZoneLevel` (sin visitar | poca práctica | dominada | muchas faltas).
- `AccessibilitySettings` con `TextSize`, `ControlSize` y `ColorVision`.

## Flujos principales
1. **Acceso:** inicio de sesión (alumno o profesor) → inicio de su rol.
2. **Alumno:** Clases futuras → día → hora → confirmación → reserva. Historial → resumen de una
   clase. Mapa de progreso → nivel de la leyenda o zona del mapa.
3. **Profesor:** aviso de la clase de hoy o Iniciar clase → Comenzar clase → Falta / Comentario
   (y su tema) → Terminar con confirmación → resumen.
4. **Ajustes:** perfil rápido o submenú → el cambio se aplica al momento en toda la app y queda
   guardado.
5. **Voz:** botón Hablar (o Y en el mando) → orden → acción: «falta en la rotonda, no ha cedido»,
   «reservar mañana a las cinco», «abrir historial», «terminar clase».
6. **Mando:** cruceta y LB/RB para moverse, A para pulsar, B para volver; en clase A anota falta, X
   comentario, Y abre la voz y Start termina.

## Decisiones de diseño

### Reto 12 · Voz
- **Órdenes con gramática propia en lugar de lenguaje libre** — un vocabulario corto y fijo es
  predecible, funciona sin conexión con el reconocedor del móvil y se puede probar con tests.
  *Descartado:* un modelo de lenguaje en la nube (latencia, coste y datos del alumno fuera del móvil).
- **Lo dictado se guarda como nota** — el profesor no tiene que escribir nada con el coche en marcha.
- **Respuesta siempre visible y, en marcha, también hablada** — si no se entiende la orden se dice y
  se ofrece repetir. *Descartado:* ejecutar la orden más parecida sin avisar.

### Reto 14 · Mando de Xbox
- **Usar el foco de Flutter y no un mapa de coordenadas** — el mando recorre los mismos elementos que
  el teclado y el lector de pantalla, así que funciona en todas las pantallas sin tocarlas.
- **Anillo de foco de 4 px** — se ve desde lejos y no depende del color. *Descartado:* solo cambiar
  el color de fondo del elemento.
- **Botones directos en la clase** — A falta, X comentario, Y voz, Start terminar: una pulsación,
  sin mirar la pantalla. Compatible con el Xbox Adaptive Controller, que expone los mismos botones.

### Reto 10 · Contexto
- **Modo noche por sensor de luz** — de noche la pantalla clara deslumbra al conducir; la histéresis
  evita cambios continuos al pasar por farolas. *Descartado:* cambiar por la hora del día.
- **Modo conducción según la velocidad** — en marcha se quitan los temas pequeños, los botones crecen
  y la confirmación se oye; parado vuelve todo. Los dos comportamientos se pueden desactivar.

### Reto 15 · Escalable
- **Clases de ventana de Material** — compacta, media y expandida deciden una o dos columnas, y el
  horizontal pone las piezas lado a lado en vez de estirarlas. *Descartado:* escalar la interfaz
  entera.
- **Ancho máximo de lectura de 720 dp** — en tablet el texto no se estira de borde a borde.
- **Test de barrido en horizontal** — recorre los flujos de alumno, profesor y modo motricidad con
  tres tamaños de texto y falla si algo se desborda.

### Reto 10 · Personalización
- **Menú con submenús y perfiles rápidos** — ver primero los grupos y después las opciones reduce
  la carga cognitiva, y un perfil deja la app lista para una persona con un toque. *Descartado:*
  una pantalla larga con todas las opciones juntas.
- **Los ajustes se suman a los del sistema** — la escala de texto de la app se multiplica por la del
  móvil, y la negrita y las animaciones reducidas del sistema también cuentan.
- **Cristal sólido y fondo liso como ajustes aparte del alto contraste** — las transparencias y el
  fondo ilustrado molestan a algunas personas aunque no necesiten más contraste; el alto contraste
  los activa siempre. *Descartado:* efectos de cristal líquido en tiempo real (pesados en móviles
  modestos).

### Reto 7 · Limitaciones físicas
- **Tres tamaños de botón con 48 dp como mínimo** — es la recomendación de Android y de WCAG 2.5.8,
  y un test la comprueba en todas las pantallas con los tres tamaños. *Descartado:* un control
  continuo de tamaño, más difícil de probar.
- **Celdas del calendario de 48 dp** — la zona táctil ocupa toda la celda y las pantallas con
  calendario estrechan sus márgenes para que siete columnas quepan en 360 dp. *Descartado:* una vista
  semanal para los botones grandes.
- **Botón físico con `HardwareKeyboard`** — teclas de volumen y play/pausa de un mando Bluetooth,
  solo en modo motricidad e ignorado con un diálogo abierto; fuera del modo el volumen funciona
  como siempre. *Descartado:* código nativo para las teclas.
- **Antirrebote de 1 s** — evita faltas dobles por temblor o mandos que repiten la tecla.
  *Descartado:* confirmar cada falta con un diálogo (obliga a mirar).
- **Confirmar con un diálogo al terminar o al pulsar Atrás** — la clase no se pierde por accidente.
  *Descartado:* «mantener pulsado para terminar», más difícil con temblor.
- **Temas de un toque solo fuera del modo motricidad** — reconocer es más rápido que dictar, pero
  en modo motricidad serían objetivos pequeños. *Descartado:* un diálogo de motivo tras cada falta.

### Reto 1 · Daltonismo
- **Codificación redundante siempre visible** — color, trama, icono y texto a la vez; no molesta a
  quien no la necesita. *Descartado:* un interruptor «Mostrar texturas».
- **Calendario: número sobre color sólido y trama en una franja inferior** — el número se lee
  siempre y la trama sigue identificando el estado. *Descartado:* trama detrás del número.
- **Cinco paletas** (estándar, protanopia, deuteranopia, tritanopia, escala de grises) — en las no
  estándar, el contraste entre los colores de cada grupo es al menos 1,5, así que también se
  distinguen por luminosidad. *Descartado:* una sola opción «rojo-verde».
- **Mapa: zonas translúcidas con trama, borde e icono** — con el relleno opaco no se veían las calles;
  al aclararlo, la trama sola no bastaba, así que cada nivel tiene además un tipo de borde y un icono.
- **Leyenda como filtro y lista en texto** — permite consultar el mapa sin distinguir ningún color, y
  funciona con lector de pantalla.

### Generales
- **Sin servidor** — la app se prueba instalando un APK. Los datos de demo dependen de la fecha
  actual y la hora sale de `nowProvider` para fijarla en los tests.
- **Recorridos por calles reales generados una vez** — `tool/routes/fetch_routes.py` los calcula
  con OSRM y la app solo lee el fichero generado; un test comprueba que solo pasan por zonas
  visitadas. *Descartado:* calcular rutas en el móvil (necesitaría un servicio en línea).
- **GPS real con modo demo** — la clase usa el GPS del móvil; el modo demo recorre una vuelta real a
  una velocidad simulada para enseñar la app sin salir a la calle.
- **Persistencia local y no servidor** — las clases y reservas quedan en el móvil; un servidor con
  cuentas reales añadiría coste y tratamiento de datos personales sin aportar a los retos.
