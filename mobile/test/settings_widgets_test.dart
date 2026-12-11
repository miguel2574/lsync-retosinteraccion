import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/core/theme.dart';
import 'package:lsync/features/accessibility/settings_widgets.dart';

void main() {
  group('SettingsGroupHeader', () {
    testWidgets('monta en MaterialApp y comprueba su texto y semántica de cabecera', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: SettingsGroupHeader('Sección de prueba')),
        ),
      );

      expect(find.text('Sección de prueba'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Sección de prueba')),
        matchesSemantics(isHeader: true, label: 'Sección de prueba'),
      );
      handle.dispose();
    });
  });

  group('SettingsMenuCard', () {
    testWidgets('monta en MaterialApp y comprueba sus textos', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(
            body: SettingsMenuCard(
              icon: Icons.text_fields,
              title: 'Texto y lectura',
              summary: 'Normal · negrita',
            ),
          ),
        ),
      );

      expect(find.text('Texto y lectura'), findsOneWidget);
      expect(find.text('Normal · negrita'), findsOneWidget);
      expect(find.byIcon(Icons.text_fields), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets(
      'tocarla llama a onTap, mide >= 48 dp de alto y su etiqueta semántica es correcta',
      (tester) async {
        final handle = tester.ensureSemantics();
        var tapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SettingsMenuCard(
                icon: Icons.palette,
                title: 'Color',
                summary: 'Estándar',
                onTap: () => tapped = true,
              ),
            ),
          ),
        );

        // Mide >= 48 dp de alto
        final size = tester.getSize(find.byType(SettingsMenuCard));
        expect(size.height, greaterThanOrEqualTo(48.0));

        // Etiqueta semántica «título. resumen» y botón
        expect(
          tester.getSemantics(find.byType(SettingsMenuCard)),
          matchesSemantics(isButton: true, label: 'Color. Estándar', hasTapAction: true),
        );
        expect(find.bySemanticsLabel('Color. Estándar'), findsOneWidget);

        // Tocarla llama a onTap
        await tester.tap(find.byType(SettingsMenuCard));
        expect(tapped, isTrue);

        handle.dispose();
      },
    );
  });

  group('SettingsSwitchTile', () {
    testWidgets('monta en MaterialApp y comprueba sus textos', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SettingsSwitchTile(
              icon: Icons.contrast,
              title: 'Alto contraste',
              subtitle: 'Colores con el máximo contraste',
              value: false,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Alto contraste'), findsOneWidget);
      expect(find.text('Colores con el máximo contraste'), findsOneWidget);
      expect(find.byIcon(Icons.contrast), findsOneWidget);
    });

    testWidgets('tocarlo llama a onChanged con el valor contrario (false -> true)', (tester) async {
      bool? changedTo;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SettingsSwitchTile(
              icon: Icons.contrast,
              title: 'Alto contraste',
              subtitle: 'Colores con el máximo contraste',
              value: false,
              onChanged: (v) => changedTo = v,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SettingsSwitchTile));
      expect(changedTo, isTrue);
    });

    testWidgets('tocarlo llama a onChanged con el valor contrario (true -> false)', (tester) async {
      bool? changedTo;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SettingsSwitchTile(
              icon: Icons.contrast,
              title: 'Alto contraste',
              subtitle: 'Colores con el máximo contraste',
              value: true,
              onChanged: (v) => changedTo = v,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SettingsSwitchTile));
      expect(changedTo, isFalse);
    });
  });

  group('SettingsNote', () {
    testWidgets('monta en MaterialApp y comprueba su texto e icono', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: SettingsNote('Por ahora estos ajustes no cambian la app.')),
        ),
      );

      expect(find.text('Por ahora estos ajustes no cambian la app.'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });

  group('SettingsPage', () {
    testWidgets('monta en MaterialApp y comprueba su estructura, título y contenido', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const SettingsPage(
            title: 'Pantalla de prueba',
            children: [Text('Contenido 1'), Text('Contenido 2')],
          ),
        ),
      );

      expect(find.text('Pantalla de prueba'), findsOneWidget);
      expect(find.text('Contenido 1'), findsOneWidget);
      expect(find.text('Contenido 2'), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });
  });

  group('SettingsGroup', () {
    testWidgets('con 3 hijos tiene 2 Divider; con 1 hijo, ninguno', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(
            body: SettingsGroup(children: [Text('Opción 1'), Text('Opción 2'), Text('Opción 3')]),
          ),
        ),
      );

      expect(find.byType(Divider), findsNWidgets(2));

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: SettingsGroup(children: [Text('Única opción')])),
        ),
      );

      expect(find.byType(Divider), findsNothing);
    });
  });
}
