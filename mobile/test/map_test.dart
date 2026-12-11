import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lsync/core/map.dart';

Widget _map({void Function(LatLng point)? onTap}) => ProviderScope(
  overrides: [mapTileUrlProvider.overrideWithValue(null)],
  child: MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 400, height: 400, child: LsMap(onTap: onTap)),
      ),
    ),
  ),
);

void main() {
  testWidgets('sin URL de teselas no monta TileLayer y muestra la atribución', (tester) async {
    await tester.pumpWidget(_map());
    await tester.pumpAndSettle();

    expect(find.byType(TileLayer), findsNothing);
    expect(find.text('© OpenStreetMap'), findsOneWidget);
  });

  testWidgets('avisa del punto tocado', (tester) async {
    LatLng? tapped;
    await tester.pumpWidget(_map(onTap: (point) => tapped = point));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FlutterMap));
    // El mapa espera 250 ms para distinguir un toque de un doble toque.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(tapped, isNotNull);
  });
}
