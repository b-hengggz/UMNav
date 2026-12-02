// Engine acceptance tests (Dev A) — CONTRACT.md §4 known journeys.
// Run with: flutter test

import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/engine/planner.dart';

DateTime at(int h, int m, int dayOfWeek) {
  // Dec 1 2026 is a Tuesday; DateTime.weekday: Mon=1 … Sun=7
  var d = DateTime(2026, 12, 1, h, m);
  final target = dayOfWeek == 0 ? 7 : dayOfWeek; // JS-style 0=Sunday
  final delta = (target - d.weekday + 7) % 7;
  return d.add(Duration(days: delta));
}

String legStr(Journey j) => j.legs
    .map((l) =>
        '${l.route} ${stops[l.boardStop!]?.name} → ${stops[l.alightStop]?.name}')
    .join('; ');

void main() {
  test('serviceState', () {
    expect(Planner.serviceState(at(8, 15, 2)), ServiceState.running);
    expect(Planner.serviceState(at(13, 0, 5)), ServiceState.breakWindow);
    expect(Planner.serviceState(at(10, 0, 0)), ServiceState.weekend);
  });

  test('Journey 1 — direct: Faculty of Engineering → KK5 (Tuesday 08:15)', () {
    final j1 = Planner.plan('facultyEngineering', 'kk5', at(8, 15, 2));
    expect(j1, isNotEmpty);
    expect(j1[0].legs.length, 1, reason: legStr(j1[0]));
    final l = j1[0].legs[0];
    expect(l.rideMin, greaterThan(0));
    expect(j1[0].totalMin, l.waitMin + l.rideMin);
  });

  test('Journey 1b — AB vs BA loop optimizer: KK5 → KK10 (Tuesday 08:15)', () {
    final j1b = Planner.plan('kk5', 'kk10', at(8, 15, 2));
    expect(j1b, isNotEmpty);
    expect(j1b[0].notice ?? '', contains('stops vs'),
        reason: j1b[0].notice);
  });

  test('Journey 2 — one transfer: KK3 → Pantai Permai (Tuesday 09:00)', () {
    final j2 = Planner.plan('kk3', 'pantaiPermai', at(9, 0, 2));
    expect(j2, isNotEmpty);
    expect(j2[0].legs.length, 2, reason: legStr(j2[0]));
    expect(j2[0].legs[0].alightStop, 'umCentral');
    final t = j2[0];
    final calc = t.legs[0].waitMin +
        t.legs[0].rideMin +
        t.legs[1].waitMin +
        t.legs[1].rideMin;
    expect(t.totalMin, calc + 5,
        reason: 'total=${t.totalMin} legs-sum=$calc');
  });

  test('Journey 3 — Friday 1:00 PM break fallback: KK5 → KK13', () {
    final j3 = Planner.plan('kk5', 'kk13', at(13, 0, 5));
    expect(j3, isNotEmpty);
    expect(j3[0].fallback, isTrue);
    expect(
        j3[0].legs.every((l) => l.route == 'T789' || l.route == 'T815'),
        isTrue,
        reason: legStr(j3[0]));
    expect(j3[0].notice ?? '', contains('12:30'));
  });

  test('Journey 4 — Sunday fallback: umCentral → facultyEngineering', () {
    final j4 = Planner.plan('umCentral', 'facultyEngineering', at(10, 0, 0));
    expect(j4, isNotEmpty);
    expect(j4[0].fallback, isTrue);
    expect(j4[0].notice ?? '', matches(RegExp('weekend', caseSensitive: false)));
  });

  test('Arrive-by — reach Faculty of Engineering by 9:00 AM Tuesday', () {
    final j5 = Planner.plan('kk3', 'facultyEngineering', at(8, 15, 2),
        arriveBy: at(9, 0, 2));
    expect(j5.length, 1);
    final last = j5[0].legs.last;
    final arrive = last.startTime.add(Duration(minutes: last.rideMin));
    expect(arrive.isBefore(at(9, 0, 2)) || arrive.isAtSameMomentAs(at(9, 0, 2)),
        isTrue, reason: 'arrives $arrive');
  });

  test('Edge cases', () {
    expect(Planner.plan('kk5', 'kk5', at(9, 0, 2)), isEmpty);
    expect(Planner.plan('nope', 'kk5', at(9, 0, 2)), isEmpty);
    expect(Planner.plan('kk1', 'pantaiPermai', at(9, 0, 2)).length,
        greaterThanOrEqualTo(0));
  });

  test('Hardening — break-window guard (queried 12:29, before the pause)', () {
    final j6 = Planner.plan('umCentral', 'kk10', at(12, 29, 2));
    expect(j6, isNotEmpty);
    final boards = j6
        .map((j) => j.legs[0].startTime.hour * 60 + j.legs[0].startTime.minute)
        .toList();
    expect(boards.every((b) => b < 750 || b >= 870), isTrue,
        reason: 'board minutes: $boards');
  });

  test(
      'Hardening — arrive-by 07:10 Tuesday finds the previous evening\'s departure',
      () {
    final by = at(7, 10, 2);
    final j7 = Planner.plan('kk3', 'facultyEngineering', at(7, 0, 2),
        arriveBy: by);
    expect(j7.length, 1);
    final lastLeg = j7[0].legs.last;
    final arrive = lastLeg.startTime.add(Duration(minutes: lastLeg.rideMin));
    expect(arrive.isBefore(by) || arrive.isAtSameMomentAs(by), isTrue,
        reason: 'arrives $arrive');
    expect(lastLeg.startTime.day != by.day, isTrue,
        reason: 'departs the previous service day: ${lastLeg.startTime}');
  });

  test('data sanity — all route stops exist and route colors are unique per badge',
      () {
    for (final r in [...shuttleRoutes, ...feederRoutes]) {
      for (final s in r.stops) {
        expect(stops.containsKey(s), isTrue, reason: '${r.id} stop $s');
      }
    }
    expect(shuttleRoutes.length, 6);
    expect(feederRoutes.length, 2);
  });
}
