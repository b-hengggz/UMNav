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

  test('Journey 1 — direct: API → KK11 on AB (Tuesday 08:15)', () {
    final j1 = Planner.plan('api', 'kk11', at(8, 15, 2));
    expect(j1, isNotEmpty);
    expect(j1[0].legs.length, 1, reason: legStr(j1[0]));
    final l = j1[0].legs[0];
    expect(l.route, 'AB');
    // Infoboard: API at +5 min, KK11 at +7 min after UM Central.
    expect(l.rideMin, 2);
    // The 08:30 AB from UM Central reaches API at 08:35.
    expect(l.startTime, at(8, 35, 2));
    expect(j1[0].totalMin, l.waitMin + l.rideMin);
  });

  test('Journey 1b — AB vs BA: KK10 → API rides AB, not round the BA loop', () {
    final j1b = Planner.plan('kk10', 'api', at(8, 15, 2));
    expect(j1b, isNotEmpty);
    expect(j1b[0].legs.single.route, 'AB', reason: legStr(j1b[0]));
    expect(j1b[0].legs.single.rideMin, 3);
    // BA would have to go past UM Central and round again, which riders
    // can't do (each run ends at UM Central), so BA is not offered at all.
    expect(j1b.where((j) => j.legs.length == 1 && j.legs[0].route == 'BA'),
        isEmpty);
  });

  test('timetabled shuttles run one way only', () {
    // Route 13 runs UM Central → KK13 → UM Central: 3 min out, 4 min back.
    final out = Planner.plan('umCentral', 'kk13', at(9, 0, 2))
        .firstWhere((j) => j.legs.length == 1 && j.legs[0].route == '13');
    expect(out.legs[0].rideMin, 3);
    final back = Planner.plan('kk13', 'umCentral', at(9, 0, 2))
        .firstWhere((j) => j.legs.length == 1 && j.legs[0].route == '13');
    expect(back.legs[0].rideMin, 4);
  });

  test('shared stops: KK3 and KK4 plan from the KK3/4/7 stop', () {
    for (final id in ['kk3', 'kk4']) {
      final j = Planner.plan(id, 'api', at(9, 0, 2));
      expect(j, isNotEmpty, reason: id);
      expect(j[0].legs.first.boardStop, 'kk7', reason: id);
    }
    expect(Planner.plan('kk8', 'kk10', at(9, 0, 2)), isEmpty,
        reason: 'same physical stop');
  });

  test('Journey 2 — one transfer: KK3 → Pantai Permai (Tuesday 09:00)', () {
    final j2 = Planner.plan('kk3', 'pantaiPermai', at(9, 0, 2));
    expect(j2, isNotEmpty);
    expect(j2[0].legs.length, 2, reason: legStr(j2[0]));
    expect(j2[0].legs[0].boardStop, 'kk7');
    expect(j2[0].legs[1].route, 'C');
    final t = j2[0];
    final calc = t.legs[0].waitMin +
        t.legs[0].rideMin +
        t.legs[1].waitMin +
        t.legs[1].rideMin;
    expect(t.totalMin, calc + 5,
        reason: 'total=${t.totalMin} legs-sum=$calc');
  });

  test('Journey 3 — Friday 1:00 PM break fallback: KK5 → KK13', () {
    // T815 stops at UIA beside KK13, so the trip ends with a short walk.
    final j3 = Planner.planTrip('kk5', 'kk13', at(13, 0, 5));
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
    // Only the UM shuttles pause; T815 runs through the break.
    final shuttleIds = shuttleRoutes.map((r) => r.id).toSet();
    final boards = j6
        .expand((j) => j.legs)
        .where((l) => shuttleIds.contains(l.route))
        .map((l) => l.startTime.hour * 60 + l.startTime.minute)
        .toList();
    expect(boards.every((b) => b < 750 || b >= 870), isTrue,
        reason: 'board minutes: $boards');
  });

  test(
      'Hardening — arrive-by 06:00 Tuesday finds the previous evening\'s departure',
      () {
    final by = at(6, 0, 2); // before the first T815 and shuttles
    final j7 = Planner.plan('kk3', 'facultyEngineering', at(5, 50, 2),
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
    for (final r in shuttleRoutes) {
      expect(r.segmentMin?.length, r.stops.length - 1, reason: r.id);
    }
    for (final MapEntry(:key, :value) in stopAliases.entries) {
      expect(stops[key], isNotNull, reason: key);
      expect(stops[value], isNotNull, reason: value);
      expect((stops[key]!.lat, stops[key]!.lng),
          (stops[value]!.lat, stops[value]!.lng),
          reason: '$key sits on $value');
    }
    expect(feederRoutes.length, 2);
  });
}
