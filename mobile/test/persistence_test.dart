import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lsync/core/clock.dart';
import 'package:lsync/features/accessibility/accessibility_settings.dart';
import 'package:lsync/features/bookings/bookings_provider.dart';
import 'package:lsync/features/bookings/models.dart';
import 'package:lsync/features/lessons/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Una "apertura" de la app: un contenedor nuevo sobre las mismas preferencias guardadas.
ProviderContainer open(SharedPreferences prefs) {
  final c = ProviderContainer(
    overrides: [
      nowProvider.overrideWithValue(testNow),
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('las reservas y las clases grabadas siguen ahí al volver a abrir la app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = open(prefs);
    final slot = slotsOn(DateTime(2026, 11, 12), first.read(bookingsProvider), testNow).first;
    first.read(bookingsProvider.notifier).book(slot, 'Maikol');
    const result = LessonResult(
      duration: Duration(minutes: 45),
      km: 12.5,
      harshBrakes: 2,
      track: [LatLng(38.99, -1.85), LatLng(38.995, -1.86)],
      events: [
        LessonEvent(
          kind: EventKind.fault,
          at: Duration(minutes: 7),
          topic: 'Rotondas',
          note: 'No ha cedido el paso',
          where: LatLng(38.991, -1.852),
        ),
        LessonEvent(kind: EventKind.comment, at: Duration(minutes: 20)),
      ],
    );
    first.read(bookingsProvider.notifier).complete('b2', result);

    final second = open(prefs);
    final all = second.read(bookingsProvider);
    expect(all.where((b) => b.start == slot.start && b.student == 'Maikol'), hasLength(1));
    final done = all.firstWhere((b) => b.id == 'b2');
    expect(done.status, BookingStatus.done);
    expect(done.faults, 1);
    final saved = done.result!;
    expect(saved.km, 12.5);
    expect(saved.harshBrakes, 2);
    expect(saved.track, hasLength(2));
    expect(saved.events.first.note, 'No ha cedido el paso');
    expect(saved.events.first.topic, 'Rotondas');
    expect(saved.events.first.where, const LatLng(38.991, -1.852));
    expect(saved.events.last.where, isNull);
  });

  test('restablecer vuelve a los datos de demo', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = open(prefs);
    final before = c.read(bookingsProvider).length;
    final slot = slotsOn(DateTime(2026, 11, 12), c.read(bookingsProvider), testNow).first;
    c.read(bookingsProvider.notifier).book(slot, 'Maikol');
    c.read(bookingsProvider.notifier).resetToDemo();
    expect(c.read(bookingsProvider), hasLength(before));
    expect(open(prefs).read(bookingsProvider), hasLength(before));
  });

  test('si lo guardado no se puede leer, arranca con la demo', () async {
    SharedPreferences.setMockInitialValues({'bookings.v1': '{esto no es json'});
    final prefs = await SharedPreferences.getInstance();
    expect(open(prefs).read(bookingsProvider), isNotEmpty);
  });
}
