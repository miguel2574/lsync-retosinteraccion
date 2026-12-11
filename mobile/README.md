# LSync · App móvil

App de autoescuela (alumno y profesor) sin servidor: reservas, clases y ajustes se guardan en el
móvil. Qué hace, el acceso de demo, los retos y cómo compilarla: [README de la raíz](../README.md).

## Stack
Flutter 3 (Dart ^3.9, solo Android) · Riverpod 2 · `shared_preferences` (ajustes, reservas y
clases) · `flutter_tts` y `speech_to_text` (voz) · `geolocator`, `sensors_plus`, `light` y
`wakelock_plus` (sensores) · `flutter_map` y `latlong2` (mapas de OpenStreetMap).

## Estructura
```
lib/
  core/        tema y tokens (LsTokens), paletas, tramas, mapa base, voz, mando, maquetación
               adaptable, formato, widgets comunes
  demo/        datos de demo: usuarios, reservas, avisos, zonas y recorridos por calles
  features/
    accessibility/   ajustes: modelo, menú y submenús (texto, pantalla, botones, color, voz)
    auth/            inicio de sesión
    context/         sensor de luz y modo noche automático
    bookings/        calendario, reservas, agenda del profesor, historial
    home/            inicio de alumno y de profesor
    lessons/         antes de la clase, clase en curso (GPS, frenazos), resumen
    notifications/   avisos
    progress/        mapa de progreso, geometría de las zonas y leyenda
    voice/           órdenes de voz y hoja de escucha
test/            tests de widget de cada pantalla y de cada ajuste
tool/
  screenshots/     capturas de todas las pantallas (vertical y horizontal) con fuentes reales
  routes/          generador de los recorridos por calles (OSRM)
```

## Empaquetado
Detalles de `android/app/build.gradle.kts`:

- Solo se incluyen librerías de **64 bits ARM** (se excluyen `armeabi-v7a`, `x86` y `x86_64`
  para ahorrar unos 10 MB). Por eso se compila con `--target-platform android-arm64`; el comando
  del README añade `android-x64`, que el empaquetado descarta. Compilar **solo** `android-x64` da un
  APK sin motor de Flutter que se cierra al abrirse.
- En un emulador x86_64 la app funciona con la traducción ARM de Android, más lenta de lo normal.
- La firma es la de depuración (también en `release`): no hay claves en el repositorio.

## Mapas
Las teselas se piden a OpenStreetMap por HTTPS (permiso `INTERNET`) y la dirección sale de
`mapTileUrlProvider` (`lib/core/map.dart`). En los tests ese proveedor se anula a `null`, así que
ningún test usa la red.

## Permisos
- `RECORD_AUDIO` y la consulta a `android.speech.RecognitionService`: órdenes de voz.
- `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION`: GPS de la clase en curso. Si se deniegan, la
  clase sigue en modo demo.
