import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

/// URL de las teselas del mapa (OpenStreetMap). En los tests se anula a null
/// para no usar la red.
final mapTileUrlProvider = Provider<String?>(
  (ref) => 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);

/// Centro de Albacete, por donde circula el recorrido de demo.
const albaceteCenter = LatLng(38.9943, -1.8585);

/// Mapa base de la clase activa y del progreso: teselas de OpenStreetMap,
/// capas extra encima y la atribución.
class LsMap extends ConsumerWidget {
  const LsMap({
    super.key,
    this.mapController,
    this.initialCenter = albaceteCenter,
    this.initialZoom = 15,
    this.interactive = true,
    this.onTap,
    this.cameraFit,
    this.children = const [],
  });

  final MapController? mapController;
  final LatLng initialCenter;
  final double initialZoom;

  /// Si es false, el mapa no responde a gestos (para el resumen de la clase).
  final bool interactive;
  final void Function(LatLng point)? onTap;

  /// Si se indica, encuadra esta cámara en vez de centrar en [initialCenter].
  final CameraFit? cameraFit;

  /// Capas que se dibujan sobre las teselas (recorrido, marcadores, zonas…).
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tileUrl = ref.watch(mapTileUrlProvider);
    final text = Theme.of(context).textTheme;
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: initialZoom,
        initialCameraFit: cameraFit,
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
        onTap: (_, point) => onTap?.call(point),
      ),
      children: [
        if (tileUrl != null)
          // En modo noche las teselas se oscurecen para que el mapa no deslumbre.
          ColorFiltered(
            colorFilter: Theme.of(context).brightness == Brightness.dark
                ? const ColorFilter.matrix([
                    0.42, 0, 0, 0, 0, //
                    0, 0.42, 0, 0, 0, //
                    0, 0, 0.5, 0, 0, //
                    0, 0, 0, 1, 0, //
                  ])
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: TileLayer(urlTemplate: tileUrl, userAgentPackageName: 'es.lsync.lsync'),
          ),
        ...children,
        Align(
          alignment: Alignment.bottomRight,
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text('© OpenStreetMap', style: text.bodySmall),
            ),
          ),
        ),
      ],
    );
  }
}
