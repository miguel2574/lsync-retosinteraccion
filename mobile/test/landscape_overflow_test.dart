import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/gamepad.dart';
import 'package:lsync/core/listener.dart';

import 'helpers.dart';

/// Recorre todas las pantallas con el móvil en horizontal (780 x 360 dp) y con cada tamaño
/// de texto, y falla en cuanto algo se sale de la pantalla (los desbordamientos de Flutter
/// llegan como excepciones). Así un cambio de diseño no vuelve a cortar nada en horizontal.
void main() {
  const sizes = ['normal', 'large', 'extraLarge'];

  Future<void> landscape(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780 * 3, 360 * 3);
    await tester.pumpAndSettle();
  }

  /// Comprueba que la pantalla actual no ha desbordado.
  void noOverflow(WidgetTester tester, String screen) {
    final error = tester.takeException();
    expect(error, isNull, reason: 'Se corta en horizontal: $screen');
  }

  Future<void> open(WidgetTester tester, Finder target, String screen) async {
    // En las listas largas, lo que no se ve aún no está construido: se desplaza hasta él.
    for (var i = 0; i < 8 && target.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    final shown = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList();
    expect(target, findsWidgets, reason: 'No se encuentra el elemento para abrir: $screen $shown');
    await tester.ensureVisible(target.first);
    await tester.pumpAndSettle();
    await tester.tap(target.first);
    await tester.pumpAndSettle();
    noOverflow(tester, screen);
  }

  Future<void> back(WidgetTester tester) async {
    appNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
  }

  for (final size in sizes) {
    testWidgets('alumno en horizontal, texto $size', (tester) async {
      await pumpApp(tester, prefs: {'a11y.textSize': size}, listener: FakeListener(const [null]));
      await landscape(tester);
      noOverflow(tester, 'inicio de sesión');
      await signIn(tester, 'maikol');
      noOverflow(tester, 'inicio del alumno');

      await open(tester, find.text('Clases futuras'), 'clases futuras');
      await back(tester);
      await open(tester, find.text('Historial de clases anteriores'), 'historial');
      await open(tester, find.textContaining('comentario'), 'resumen desde el historial');
      await back(tester);
      await back(tester);
      await open(tester, find.text('Mapa de progreso'), 'mapa de progreso');
      await back(tester);
      await open(tester, find.byTooltip('Avisos'), 'avisos');
      await back(tester);

      // La hoja de voz, en su estado más alto: no ha entendido y enseña los ejemplos.
      await open(tester, find.text('Hablar'), 'hoja de voz');
      expect(find.text('No te he entendido'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await open(tester, find.byTooltip('Ajustes y accesibilidad'), 'ajustes');
      for (final menu in ['Texto y lectura', 'Pantalla', 'Botones y motricidad', 'Color', 'Voz']) {
        await open(tester, find.text(menu), 'ajustes: $menu');
        await back(tester);
      }
    });

    testWidgets('profesor en horizontal, texto $size', (tester) async {
      await pumpApp(tester, prefs: {'a11y.textSize': size, 'lesson.realGps': false});
      await landscape(tester);
      await signIn(tester, 'pepe');
      noOverflow(tester, 'inicio del profesor');
      await open(tester, find.text('Mis próximas clases'), 'agenda');
      await back(tester);
      await open(tester, find.text('Iniciar clase'), 'tu clase');

      await tester.tap(find.text('Comenzar clase'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      noOverflow(tester, 'clase en curso');
      await tester.tap(find.text('Falta'));
      await tester.pump(const Duration(seconds: 1));
      noOverflow(tester, 'clase con una falta');

      await tester.tap(find.text('Terminar clase'));
      await tester.pump(const Duration(milliseconds: 500));
      noOverflow(tester, 'diálogo de terminar');
      await tester.tap(find.text('Terminar'));
      await tester.pumpAndSettle();
      noOverflow(tester, 'resumen');
    });

    testWidgets('modo motricidad en horizontal, texto $size', (tester) async {
      await pumpApp(
        tester,
        prefs: {'a11y.textSize': size, 'a11y.motorMode': true, 'a11y.controlSize': 'large'},
      );
      await landscape(tester);
      await signIn(tester, 'pepe');
      await open(tester, find.text('Iniciar clase'), 'tu clase (motricidad)');
      await tester.tap(find.text('Comenzar clase'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      noOverflow(tester, 'clase en modo motricidad');
      await tester.tap(find.text('Terminar clase'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Terminar'));
      await tester.pumpAndSettle();
    });
  }
}
