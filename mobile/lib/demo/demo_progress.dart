import '../features/progress/models.dart';
import 'demo_streets.dart';

/// Zonas hexagonales de demo, con las clases y faltas de cada una. Cada una lleva el nombre del
/// barrio de Albacete que cae en su centro (según OpenStreetMap).
const demoZones = <Zone>[
  // Centro
  Zone(id: 'centro', name: 'Centro', q: 0, r: 0, classes: 5, faults: 2),
  Zone(id: 'plaza-mayor', name: 'Polígono de San Antón', q: 1, r: 0, classes: 4, faults: 7),
  Zone(id: 'estacion', name: 'San Antonio Abad', q: 1, r: -1, classes: 3, faults: 1),
  Zone(id: 'universidad', name: 'Industria', q: 0, r: -1, classes: 2, faults: 0),
  Zone(id: 'hospital', name: 'Fátima', q: -1, r: 0, classes: 3, faults: 2),
  Zone(id: 'ronda-sur', name: 'Franciscanos', q: -1, r: 1, classes: 4, faults: 1),
  Zone(id: 'mercado', name: 'Carretas-Huerta de Marzo', q: 0, r: 1, classes: 2, faults: 4),
  // Periferia
  Zone(id: 'poligono', name: 'La Estrella', q: 2, r: 0, classes: 1, faults: 0),
  Zone(id: 'ronda-este', name: 'Estación Los Llanos', q: 2, r: -1, classes: 2, faults: 1),
  Zone(id: 'autovia', name: 'Autovía de Alicante', q: 2, r: -2, classes: 0, faults: 0),
  Zone(id: 'parque-norte', name: 'Ronda Norte', q: 1, r: -2, classes: 1, faults: 0),
  Zone(id: 'campus', name: 'Congo', q: 0, r: -2, classes: 0, faults: 0),
  Zone(id: 'barrio-alto', name: 'El Pilar', q: -1, r: -1, classes: 3, faults: 6),
  Zone(id: 'ronda-oeste', name: 'San Pablo', q: -2, r: 0, classes: 1, faults: 1),
  Zone(id: 'huertas', name: 'Santa Teresa', q: -2, r: 1, classes: 0, faults: 0),
  Zone(id: 'estadio', name: 'Pedro Lamata', q: -2, r: 2, classes: 0, faults: 0),
  Zone(id: 'glorieta-sur', name: 'Parque Sur', q: -1, r: 2, classes: 2, faults: 1),
  Zone(id: 'barrio-nuevo', name: 'Hermanos Falcó', q: 0, r: 2, classes: 0, faults: 0),
  Zone(id: 'avenida-principal', name: 'La Milagrosa', q: 1, r: 1, classes: 3, faults: 0),
];

/// Recorridos GPS de tres clases, por calles reales (ver `demo_streets.dart`). Solo pasan por
/// zonas visitadas.
const demoRoutes = <GpsRoute>[route1Streets, route2Streets, route3Streets];
