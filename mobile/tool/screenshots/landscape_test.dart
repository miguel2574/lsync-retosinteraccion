// Capturas de las pantallas con el móvil en horizontal (780 x 360 dp), para revisar el
// diseño. Se lanza a mano con
//   flutter test --update-goldens tool/screenshots/landscape_test.dart
// y deja los PNG en tool/screenshots/out/landscape/.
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
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _landscape(WidgetTester tester) async {
  tester.view.physicalSize = const Size(780 * 3, 360 * 3);
  await tester.pumpAndSettle();
}

Future<void> _shot(String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('out/landscape/$name.png'));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Desplaza hasta el texto (si hace falta) y lo pulsa.
Future<void> _tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await _settle(tester);
  await tester.tap(find.text(label).first);
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _settle(tester);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('alumno', (tester) async {
    await pumpApp(tester);
    await _landscape(tester);
    await _shot('01_login');
    await signIn(tester, 'maikol');
    await _shot('02_inicio_alumno');
    for (final (label, name) in [
      ('Clases futuras', '03_clases_futuras'),
      ('Historial de clases anteriores', '04_historial'),
      ('Mapa de progreso', '05_progreso'),
    ]) {
      await _tapText(tester, label);
      await _shot(name);
      await _back(tester);
    }
    await tester.tap(find.byTooltip('Avisos'));
    await _settle(tester);
    await _shot('06_avisos');
    await _back(tester);
    await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
    await _settle(tester);
    await _shot('07_ajustes');
    await _tapText(tester, 'Botones y motricidad');
    await _shot('08_ajustes_botones');
  });

  testWidgets('profesor', (tester) async {
    await pumpApp(tester);
    await _landscape(tester);
    await signIn(tester, 'pepe');
    await _shot('10_inicio_profesor');
    await _tapText(tester, 'Mis próximas clases');
    await _shot('11_agenda');
    await _back(tester);
    await _tapText(tester, 'Iniciar clase');
    await _shot('12_tu_clase');
    await tester.tap(find.text('Demo'));
    await _settle(tester);
    await tester.tap(find.text('Comenzar clase'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Falta').last);
    await tester.pump(const Duration(milliseconds: 300));
    await _shot('13_clase');
    await tester.tap(find.text('Terminar clase').last);
    await _settle(tester);
    await tester.tap(find.text('Terminar').last);
    await _settle(tester);
    await _shot('14_resumen');
  });
}
