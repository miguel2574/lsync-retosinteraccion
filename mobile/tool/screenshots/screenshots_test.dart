// Capturas de todas las pantallas con fuentes reales, para revisar el diseño y para la memoria.
// No forma parte de `flutter test`: se lanza a mano con
//   flutter test --update-goldens tool/screenshots/screenshots_test.dart
// y deja los PNG en tool/screenshots/out/.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart';

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/sdks/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String f) async =>
      ByteData.sublistView(await File('$dir/$f').readAsBytes());

  final roboto = FontLoader('Roboto');
  for (final f in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
    'Roboto-Light.ttf',
  ]) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _settle(tester);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('alumno', (tester) async {
    await pumpApp(tester, heightDp: 780);
    await _shot(tester, '01_login');
    await signIn(tester, 'maikol');
    await _shot(tester, '02_home_alumno');

    await _tap(tester, 'Clases futuras');
    await _shot(tester, '03_clases_futuras');
    await tester.ensureVisible(find.text('10:00').first);
    await _settle(tester);
    await tester.tap(find.text('10:00').first);
    await _settle(tester);
    await _shot(tester, '04_confirmar_reserva');
    await _tap(tester, 'Volver');
    await _back(tester);

    await _tap(tester, 'Historial de clases anteriores');
    await _shot(tester, '05_historial');
    await tester.tap(find.textContaining('comentario').first);
    await _settle(tester);
    await _shot(tester, '05b_resumen_desde_historial');
    await _back(tester);
    await _back(tester);

    await _tap(tester, 'Mapa de progreso');
    await _shot(tester, '06_progreso');
    await _tap(tester, 'Muchas faltas (3)');
    await _shot(tester, '06b_progreso_filtro_faltas');
    await _back(tester);

    await tester.tap(find.byTooltip('Avisos'));
    await _settle(tester);
    await _shot(tester, '07_avisos');
    await _back(tester);

    await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
    await _settle(tester);
    await _shot(tester, '08_ajustes');
    await _tap(tester, 'Color');
    await _shot(tester, '09_ajustes_color');
    await _back(tester);
    await _tap(tester, 'Botones y motricidad');
    await _shot(tester, '10_ajustes_botones');
    await _back(tester);
    await _tap(tester, 'Texto y lectura');
    await _shot(tester, '11_ajustes_texto');
  });

  testWidgets('profesor', (tester) async {
    await pumpApp(tester, heightDp: 780);
    await signIn(tester, 'pepe');
    await _shot(tester, '20_home_profesor');

    await _tap(tester, 'Mis próximas clases');
    await _shot(tester, '21_agenda_profesor');
    await _back(tester);

    await _tap(tester, 'Historial');
    await _shot(tester, '22_historial_profesor');
    await _back(tester);

    await tester.tap(find.byTooltip('Avisos'));
    await _settle(tester);
    await _shot(tester, '22b_avisos_profesor');
    await _back(tester);

    await tester.tap(find.text('Iniciar clase').last);
    await _settle(tester);
    await _shot(tester, '23_tu_clase');
    await _tap(tester, 'Comenzar clase');
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Falta').last);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Comentario').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Rotondas'));
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, '24_clase_en_curso');
    await tester.tap(find.text('Terminar clase').last);
    await _settle(tester);
    await _shot(tester, '25_terminar_clase');
    await tester.tap(find.text('Terminar').last);
    await _settle(tester);
    await _shot(tester, '26_resumen');
  });

  testWidgets('accesibilidad', (tester) async {
    await pumpApp(
      tester,
      heightDp: 780,
      prefs: {'a11y.colorVision': 'deuteranopia', 'a11y.controlSize': 'large'},
    );
    await signIn(tester, 'maikol');
    await _tap(tester, 'Clases futuras');
    await _shot(tester, '30_calendario_deuteranopia_grandes');
  });

  testWidgets('motricidad', (tester) async {
    await pumpApp(tester, heightDp: 780, prefs: {'a11y.motorMode': true});
    await signIn(tester, 'pepe');
    await _tap(tester, 'Iniciar clase');
    await _tap(tester, 'Comenzar clase');
    await tester.pump(const Duration(seconds: 3));
    await _shot(tester, '31_clase_modo_motricidad');
  });
}
