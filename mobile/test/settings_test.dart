import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/accessibility/buttons_settings_screen.dart';
import 'package:lsync/features/accessibility/color_settings_screen.dart';
import 'package:lsync/features/accessibility/display_settings_screen.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';
import 'package:lsync/features/accessibility/text_settings_screen.dart';
import 'package:lsync/features/accessibility/voice_settings_screen.dart';
import 'package:lsync/features/home/home_screen.dart';

import 'helpers.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajustes y accesibilidad'));
  await tester.pumpAndSettle();
}

/// `tester.pageBack()` busca el tooltip «Back», que no existe con la app en
/// español; se vuelve con el `Navigator` directamente.
Future<void> _goBack(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra perfiles, tarjetas y cerrar sesión; Estándar marcado', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    expect(find.text('Perfiles rápidos'), findsOneWidget);
    expect(find.text('Personalizar'), findsOneWidget);
    expect(find.text('Estándar'), findsNWidgets(3)); // perfil, resumen de Pantalla y ahora Color
    expect(find.text('Baja visión'), findsOneWidget);
    expect(find.text('Motricidad'), findsOneWidget);
    expect(find.text('Lectura fácil'), findsOneWidget);

    for (final title in ['Texto y lectura', 'Pantalla', 'Botones y motricidad', 'Color', 'Voz']) {
      expect(find.widgetWithText(SettingsMenuCard, title), findsOneWidget);
    }
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Normales'), findsOneWidget);
    expect(find.text('Activadas'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('profile-standard')),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('cada tarjeta abre su submenú y al volver sigue el menú', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    final targets = <(String, Type)>[
      ('Texto y lectura', TextSettingsScreen),
      ('Pantalla', DisplaySettingsScreen),
      ('Botones y motricidad', ButtonsSettingsScreen),
      ('Color', ColorSettingsScreen),
      ('Voz', VoiceSettingsScreen),
    ];
    for (final (title, type) in targets) {
      await tester.tap(find.widgetWithText(SettingsMenuCard, title));
      await tester.pumpAndSettle();
      expect(find.byType(type), findsOneWidget);
      await _goBack(tester);
      expect(find.text('Personalizar'), findsOneWidget);
    }
  });

  testWidgets('activar negrita actualiza el resumen y muestra «Personalizado»', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    await tester.tap(find.widgetWithText(SettingsMenuCard, 'Texto y lectura'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SettingsSwitchTile, 'Texto en negrita'));
    await tester.pumpAndSettle();
    await _goBack(tester);

    expect(find.text('Normal · negrita'), findsOneWidget);
    expect(find.text('Personalizado: has cambiado ajustes sueltos'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);
  });

  testWidgets('Baja visión se marca, actualiza el resumen y aplica tema y escala', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    await tester.tap(find.text('Baja visión'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('profile-lowVision')),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(find.text('Alto contraste · Cristal sólido · Fondo liso'), findsOneWidget);

    await _goBack(tester);

    final context = tester.element(find.byType(HomeScreen));
    expect(Theme.of(context).colorScheme, const ColorScheme.highContrastLight());
    expect(MediaQuery.of(context).textScaler.scale(10), moreOrLessEquals(14));
  });

  testWidgets('con Baja visión activo no hay desbordamientos en el menú', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    await tester.tap(find.text('Baja visión'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('cerrar sesión vuelve al inicio de sesión', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('los avisos se abren desde la barra inferior', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    await tester.tap(find.byTooltip('Avisos'));
    await tester.pumpAndSettle();
    expect(find.text('Tu próxima clase está reservada'), findsOneWidget);
  });

  testWidgets('arranque con preferencia de color muestra Tritanopia en el resumen de Color', (
    tester,
  ) async {
    await pumpApp(tester, heightDp: 1600, prefs: {'a11y.colorVision': 'tritanopia'});
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    expect(find.text('Tritanopia'), findsOneWidget);
  });

  testWidgets('arranque con tamaño grande y modo motricidad muestra «Grandes · modo motricidad»', (
    tester,
  ) async {
    await pumpApp(
      tester,
      heightDp: 1600,
      prefs: {'a11y.controlSize': 'large', 'a11y.motorMode': true},
    );
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    expect(find.text('Grandes · modo motricidad'), findsOneWidget);
  });

  testWidgets('al aplicar perfil Motricidad se actualiza el resumen de Botones', (tester) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    await tester.tap(find.text('Motricidad'));
    await tester.pumpAndSettle();

    expect(find.text('Grandes · modo motricidad'), findsOneWidget);
  });

  testWidgets('en Ajustes, el título de cada tarjeta de perfil está a 16 del borde izquierdo', (
    tester,
  ) async {
    await pumpApp(tester, heightDp: 1600);
    await signIn(tester, 'maikol');
    await _openSettings(tester);

    for (final profile in AccessibilityProfile.values) {
      final cardFinder = find.byKey(ValueKey('profile-${profile.name}'));
      expect(cardFinder, findsOneWidget);
      final titleFinder = find.descendant(of: cardFinder, matching: find.text(profile.label));
      expect(titleFinder, findsOneWidget);

      final cardLeft = tester.getTopLeft(cardFinder).dx;
      final titleLeft = tester.getTopLeft(titleFinder).dx;
      expect(titleLeft - cardLeft, moreOrLessEquals(16.0, epsilon: 0.1));
    }
  });

  testWidgets(
    'tras iniciar sesión como pepe, las descripciones de Iniciar clase y de Mis próximas clases terminan a la misma altura',
    (tester) async {
      await pumpApp(tester);
      await signIn(tester, 'pepe');

      final dy1 = tester.getBottomLeft(find.text('GPS, velocidad y comentarios por voz')).dy;
      final dy2 = tester.getBottomLeft(find.text('4 clases reservadas')).dy;
      expect((dy1 - dy2).abs(), lessThanOrEqualTo(1.0));
    },
  );

  testWidgets(
    'tras iniciar sesión como pepe, el título y la descripción de las tarjetas no limitan maxLines',
    (tester) async {
      await pumpApp(tester);
      await signIn(tester, 'pepe');

      expect(tester.widget<Text>(find.text('Mis próximas clases')).maxLines, isNull);
      expect(tester.widget<Text>(find.text('4 clases reservadas')).maxLines, isNull);
    },
  );
}
