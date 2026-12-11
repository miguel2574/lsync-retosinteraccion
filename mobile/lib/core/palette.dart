import 'package:flutter/material.dart';

import '../features/accessibility/accessibility_settings.dart';

/// Paleta de colores para estados del calendario y zonas del mapa según el tipo de visión.
@immutable
class LsPalette {
  const LsPalette({
    required this.free,
    required this.booked,
    required this.done,
    required this.zoneUnvisited,
    required this.zoneLow,
    required this.zoneMastered,
    required this.zoneFaults,
  });

  final Color free;
  final Color booked;
  final Color done;
  final Color zoneUnvisited;
  final Color zoneLow;
  final Color zoneMastered;
  final Color zoneFaults;

  static const Color _unvisited = Color(0xFF8E8E98);

  static const standard = LsPalette(
    free: Color(0xFF2E7D32),
    booked: Color(0xFF1565C0),
    done: Color(0xFF6A1B9A),
    zoneUnvisited: _unvisited,
    zoneLow: Color(0xFFF9A825),
    zoneMastered: Color(0xFF2E7D32),
    zoneFaults: Color(0xFFC62828),
  );

  static const protanopia = LsPalette(
    free: Color(0xFF0072B2),
    booked: Color(0xFFE69F00),
    done: Color(0xFF1A1A1A),
    zoneUnvisited: _unvisited,
    zoneLow: Color(0xFFF0E442),
    zoneMastered: Color(0xFF003F7F),
    zoneFaults: Color(0xFFD55E00),
  );

  static const deuteranopia = LsPalette(
    free: Color(0xFF0072B2),
    booked: Color(0xFFE69F00),
    done: Color(0xFF882255),
    zoneUnvisited: _unvisited,
    zoneLow: Color(0xFFF0E442),
    zoneMastered: Color(0xFF003F7F),
    zoneFaults: Color(0xFFD55E00),
  );

  static const tritanopia = LsPalette(
    free: Color(0xFF00897B),
    booked: Color(0xFFF4A582),
    done: Color(0xFF4A1486),
    zoneUnvisited: _unvisited,
    zoneLow: Color(0xFFFDD0A2),
    zoneMastered: Color(0xFF00441B),
    zoneFaults: Color(0xFFD7301F),
  );

  static const monochrome = LsPalette(
    free: Color(0xFF1A1A1A),
    booked: Color(0xFF5E5E5E),
    done: Color(0xFFA3A3A3),
    zoneUnvisited: _unvisited,
    zoneLow: Color(0xFFB0B0B0),
    zoneMastered: Color(0xFF5E5E5E),
    zoneFaults: Color(0xFF1A1A1A),
  );

  static LsPalette of(ColorVision v) => switch (v) {
    ColorVision.standard => standard,
    ColorVision.protanopia => protanopia,
    ColorVision.deuteranopia => deuteranopia,
    ColorVision.tritanopia => tritanopia,
    ColorVision.monochrome => monochrome,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LsPalette &&
          other.free == free &&
          other.booked == booked &&
          other.done == done &&
          other.zoneUnvisited == zoneUnvisited &&
          other.zoneLow == zoneLow &&
          other.zoneMastered == zoneMastered &&
          other.zoneFaults == zoneFaults;

  @override
  int get hashCode =>
      Object.hash(free, booked, done, zoneUnvisited, zoneLow, zoneMastered, zoneFaults);
}
