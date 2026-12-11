import 'package:flutter_test/flutter_test.dart';
import 'package:lsync/features/progress/models.dart';
import 'package:lsync/features/progress/zone_map.dart';

import 'helpers.dart';

Future<void> _openProgress(WidgetTester tester, String user, String tile) async {
  await pumpApp(tester, heightDp: 1400);
  await signIn(tester, user);
  await tester.tap(find.text(tile));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el alumno entra desde el inicio y ve el resumen', (tester) async {
    await _openProgress(tester, 'maikol', 'Mapa de progreso');

    expect(find.text('Mapa de progreso'), findsOneWidget);
    expect(find.text('Demostración: recorridos GPS simulados de las clases.'), findsOneWidget);
    expect(find.text('Has conducido por 14 de 19 zonas'), findsOneWidget);
  });

  testWidgets('tocar una zona muestra su detalle y volver a tocarla lo quita', (tester) async {
    final semantics = tester.ensureSemantics();
    await _openProgress(tester, 'maikol', 'Mapa de progreso');

    expect(find.text('Toca una zona del mapa para ver el detalle.'), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel(RegExp('^El Pilar:')));
    await tester.pumpAndSettle();

    expect(find.text('El Pilar'), findsOneWidget);
    expect(find.text('3 clases · 6 faltas'), findsOneWidget);
    expect(find.text('Muchas faltas'), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel(RegExp('^El Pilar:')));
    await tester.pumpAndSettle();

    expect(find.text('Toca una zona del mapa para ver el detalle.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('el interruptor apaga los recorridos GPS', (tester) async {
    await _openProgress(tester, 'maikol', 'Mapa de progreso');
    expect(tester.widget<ZoneMap>(find.byType(ZoneMap)).showRoutes, isTrue);

    await tester.tap(find.text('Mostrar recorridos GPS'));
    await tester.pumpAndSettle();

    expect(tester.widget<ZoneMap>(find.byType(ZoneMap)).showRoutes, isFalse);
  });

  testWidgets('el profesor abre el progreso de su alumno', (tester) async {
    await _openProgress(tester, 'pepe', 'Progreso de alumnos');

    expect(find.text('Progreso de Maikol'), findsOneWidget);
    expect(find.text('Has conducido por 14 de 19 zonas'), findsOneWidget);
  });

  testWidgets('la leyenda filtra las zonas por nivel y las lista en texto', (tester) async {
    await _openProgress(tester, 'maikol', 'Mapa de progreso');
    ZoneMap map() => tester.widget<ZoneMap>(find.byType(ZoneMap));
    expect(map().highlight, isNull);

    await tester.tap(find.text('Muchas faltas (3)'));
    await tester.pumpAndSettle();
    expect(map().highlight, ZoneLevel.faults);
    expect(
      find.text('Muchas faltas: Polígono de San Antón, Carretas-Huerta de Marzo, El Pilar.'),
      findsOneWidget,
    );

    // Tocar el mismo nivel vuelve a enseñar todas las zonas.
    await tester.tap(find.text('Muchas faltas (3)'));
    await tester.pumpAndSettle();
    expect(map().highlight, isNull);
    expect(find.textContaining('Muchas faltas:'), findsNothing);
  });
}
