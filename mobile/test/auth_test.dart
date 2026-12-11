import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('la app arranca en el login de Autoescuela Pepe', (tester) async {
    await pumpApp(tester);

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Autoescuela Pepe'), findsOneWidget);
    expect(find.text('Cambiar de autoescuela'), findsNothing);
  });

  testWidgets('unas credenciales incorrectas muestran un error', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Usuario'), 'maikol');
    await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'mal');
    await tester.tap(find.text('Conectar'));
    await tester.pumpAndSettle();

    expect(find.text('Usuario o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('el alumno entra en su inicio y el profesor en el suyo', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'maikol');
    expect(find.text('Hola, Maikol'), findsOneWidget);
    expect(find.text('Clases futuras'), findsOneWidget);
    expect(find.text('Iniciar clase'), findsNothing);
  });

  testWidgets('el profesor ve iniciar clase y su agenda', (tester) async {
    await pumpApp(tester);
    await signIn(tester, 'pepe');
    expect(find.text('Hola, Pepe M.'), findsOneWidget);
    expect(find.text('Iniciar clase'), findsOneWidget);
    expect(find.text('Mis próximas clases'), findsOneWidget);
  });
}
