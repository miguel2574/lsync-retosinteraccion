import 'package:flutter/material.dart';

import '../../core/palette.dart';
import '../../core/patterns.dart';

/// Estado de un día en el calendario. Se distingue por el color, la trama, el icono y el texto.
enum DayStatus { free, booked, done }

extension DayStatusInfo on DayStatus {
  String get label => switch (this) {
    DayStatus.free => 'Libre',
    DayStatus.booked => 'Reservada',
    DayStatus.done => 'Realizada',
  };

  Color colorIn(LsPalette p) => switch (this) {
    DayStatus.free => p.free,
    DayStatus.booked => p.booked,
    DayStatus.done => p.done,
  };

  FillPattern get pattern => switch (this) {
    DayStatus.free => FillPattern.solid,
    DayStatus.booked => FillPattern.stripes,
    DayStatus.done => FillPattern.dots,
  };

  IconData get icon => switch (this) {
    DayStatus.free => Icons.add,
    DayStatus.booked => Icons.event,
    DayStatus.done => Icons.check,
  };
}
