"""Genera lib/demo/demo_streets.dart con recorridos reales por calles de Albacete.

Pide cada recorrido al servidor público de OSRM (perfil de coche, datos de OpenStreetMap),
simplifica la línea y la escribe como constantes de Dart. La app no llama a OSRM: solo usa
el fichero generado, así que funciona sin servidor.

Uso (desde mobile/):  python tool/routes/fetch_routes.py
"""

import json
import sys
import math
import urllib.request

OUT = 'lib/demo/demo_streets.dart'

CENTER = (38.9943, -1.8585)  # albaceteCenter en lib/core/map.dart
RADIUS = 450.0  # zoneRadiusMeters en lib/features/progress/zone_geo.dart
M_PER_DEG = 111320.0
M_PER_DEG_LON = M_PER_DEG * math.cos(math.radians(CENTER[0]))

ZONES = {
    'centro': (0, 0), 'plaza-mayor': (1, 0), 'estacion': (1, -1), 'universidad': (0, -1),
    'hospital': (-1, 0), 'ronda-sur': (-1, 1), 'mercado': (0, 1), 'poligono': (2, 0),
    'ronda-este': (2, -1), 'barrio-alto': (-1, -1), 'ronda-oeste': (-2, 0),
    'glorieta-sur': (-1, 2), 'avenida-principal': (1, 1),
}


def zone_center(zone_id):
    q, r = ZONES[zone_id]
    east = math.sqrt(3) * RADIUS * (q + r / 2)
    north = -1.5 * RADIUS * r
    return (CENTER[0] + north / M_PER_DEG, CENTER[1] + east / M_PER_DEG_LON)


# Recorridos del mapa de progreso, por los centros de estas zonas. Elegidos para que todo el
# trazado quede dentro de zonas visitadas de demo_progress.dart (lo comprueba un test): por
# ejemplo, ir a Ronda Este obliga a salir por la ronda norte, fuera de la cuadrícula.
PROGRESS = {
    'route1': ['centro', 'plaza-mayor', 'avenida-principal', 'poligono'],
    'route2': ['centro', 'hospital', 'barrio-alto', 'ronda-oeste'],
    'route3': ['centro', 'mercado', 'ronda-sur', 'hospital'],
}

# Clase en curso: vuelta por el centro (Altozano, Paseo de la Libertad, Abelardo Sánchez).
LESSON = [
    (38.9958, -1.8562), (38.9990, -1.8525), (38.9978, -1.8500),
    (38.9925, -1.8535), (38.9905, -1.8560), (38.9945, -1.8580), (38.9958, -1.8562),
]


def osrm(points):
    coords = ';'.join(f'{lon:.6f},{lat:.6f}' for lat, lon in points)
    url = (
        f'https://router.project-osrm.org/route/v1/driving/{coords}'
        '?overview=full&geometries=geojson&continue_straight=true'
    )
    req = urllib.request.Request(url, headers={'User-Agent': 'lsync-demo-routes'})
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = json.load(resp)
    if data.get('code') != 'Ok':
        raise SystemExit(f'OSRM: {data.get("code")} {data.get("message")}')
    route = data['routes'][0]
    return [(lat, lon) for lon, lat in route['geometry']['coordinates']], route['distance']


def _dist(a, b):
    return math.hypot((a[0] - b[0]) * M_PER_DEG, (a[1] - b[1]) * M_PER_DEG_LON)


def simplify(points, tolerance=4.0):
    """Douglas-Peucker en metros: quita puntos que no cambian la forma."""
    if len(points) < 3:
        return points

    def seg_dist(p, a, b):
        ax, ay = 0.0, 0.0
        bx, by = (b[1] - a[1]) * M_PER_DEG_LON, (b[0] - a[0]) * M_PER_DEG
        px, py = (p[1] - a[1]) * M_PER_DEG_LON, (p[0] - a[0]) * M_PER_DEG
        length2 = bx * bx + by * by
        if length2 == 0:
            return math.hypot(px, py)
        t = max(0, min(1, (px * bx + py * by) / length2))
        return math.hypot(px - t * bx, py - t * by)

    best, index = 0.0, 0
    for i in range(1, len(points) - 1):
        d = seg_dist(points[i], points[0], points[-1])
        if d > best:
            best, index = d, i
    if best <= tolerance:
        return [points[0], points[-1]]
    return simplify(points[: index + 1], tolerance)[:-1] + simplify(points[index:], tolerance)


def dart_list(name, points, doc):
    body = ',\n'.join(f'  LatLng({lat:.6f}, {lon:.6f})' for lat, lon in points)
    return f'/// {doc}\nconst {name} = <LatLng>[\n{body},\n];\n'


def main():
    preview = {}
    parts = [
        '// GENERADO por tool/routes/fetch_routes.py: no editar a mano.\n'
        '// Recorridos por calles reales de Albacete (OSRM sobre datos de OpenStreetMap).\n\n'
        "import 'package:latlong2/latlong.dart';\n"
    ]
    for name, zones in PROGRESS.items():
        points, meters = osrm([zone_center(z) for z in zones])
        points = simplify(points)
        preview[name] = points
        parts.append(dart_list(
            f'{name}Streets', points,
            f'Clase por {", ".join(zones)} ({meters / 1000:.1f} km, {len(points)} puntos).',
        ))
        print(name, f'{meters / 1000:.1f} km', len(points), 'puntos')
    points, meters = osrm(LESSON)
    points = simplify(points, 2.0)
    preview['lesson'] = points
    preview['zones'] = {z: zone_center(z) for z in ZONES}
    parts.append(dart_list(
        'lessonStreets', points,
        f'Vuelta de la clase en curso por el centro ({meters / 1000:.1f} km, {len(points)} puntos).',
    ))
    print('lesson', f'{meters / 1000:.1f} km', len(points), 'puntos')
    with open(OUT, 'w', encoding='utf8') as f:
        f.write('\n'.join(parts))
    if len(sys.argv) > 1:  # GeoJSON para revisar los trazados sobre un mapa
        with open(sys.argv[1], 'w', encoding='utf8') as f:
            json.dump(preview, f)


if __name__ == '__main__':
    main()
