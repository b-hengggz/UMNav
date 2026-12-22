// KK13 to Faculty of Science: buses 13, D and RapidKL T815 all go there.
// Covers the morning starting points, T815's published times and the
// one-trip-per-bus results.

import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/rapidkl_times.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/engine/planner.dart';
import 'package:umnav/ui/journey_map.dart';

DateTime tue(int h, int m) => DateTime(2026, 12, 22, h, m);
DateTime sun(int h, int m) => DateTime(2026, 12, 20, h, m);

String hhmm(DateTime t) =>
    '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// The next direct bus on [route], as "board time".
String? nextBus(String route, String from, String to, DateTime when) {
  final j = Planner.plan(from, to, when)
      .where((j) => j.legs.length == 1 && j.legs.single.route == route)
      .firstOrNull;
  return j == null ? null : hhmm(j.legs.single.startTime);
}

List<String> firstBuses(List<Journey> js) =>
    [for (final j in js) j.legs.isEmpty ? 'walk' : j.legs.first.route];

void main() {
  group('first five trips start part-way round', () {
    test('bus 13 leaves KK13 at 9:30, not three minutes later', () {
      expect(nextBus('13', 'kk13', 'umCentral', tue(9, 11)), '9:30');
    });

    test('bus D leaves International House at 9:00 and KK13 at 9:11', () {
      expect(nextBus('D', 'internationalHouse', 'umCentral', tue(8, 50)),
          '9:00');
      expect(nextBus('D', 'kk13', 'umCentral', tue(9, 5)), '9:11');
    });

    test('from the 10:00 trip on, both start at UM Central', () {
      expect(nextBus('13', 'kk13', 'umCentral', tue(9, 45)), '10:03');
      expect(nextBus('D', 'kk13', 'umCentral', tue(9, 45)), '10:17');
    });

    test('stops before the starting point are not served by those trips', () {
      expect(nextBus('13', 'umCentral', 'kk13', tue(9, 0)), '10:00');
    });
  });

  group('T815 follows the RapidKL timetable', () {
    test('it keeps running through the lunch break and at weekends', () {
      for (final when in [tue(13, 0), sun(13, 0)]) {
        final js = Planner.planTrip('kk13', 'facultyScience', when);
        final t815 = js.firstWhere((j) => j.legs.first.route == 'T815');
        expect(t815.legs.first.boardStop, 'uiaSelatan');
        expect(t815.legs.first.waitMin, lessThanOrEqualTo(30));
        expect(t815.fallback, isTrue);
      }
    });

    test('it is offered while the UM shuttles run', () {
      final js = Planner.planTrip('kk13', 'facultyScience', tue(9, 15));
      expect(firstBuses(js), containsAll(['13', 'D', 'T815']));
    });

    test('it runs one way: KK13 riders come back via the UIA stop', () {
      expect(Planner.plan('umCentral', 'uiaSelatan', sun(13, 0))
              .where((j) => j.legs.length == 1),
          isEmpty);
      final back = Planner.planTrip('umCentral', 'kk13', sun(13, 0)).first;
      expect(back.legs.single.alightStop, 'uiaAisyah');
      expect(back.walkTo!.estimated, isFalse);
    });

    test('a stop passed twice boards the nearer pass', () {
      // T815 calls at UM Central before and after its loop round campus.
      final j = Planner.plan('umCentral', 'kk1', sun(13, 0))
          .firstWhere((j) => j.legs.length == 1 && j.legs.first.route == 'T815');
      expect(j.legs.single.rideMin, lessThan(8));
      expect(legStopIds(j.legs.single), ['umCentral', 'pasum', 'kk1']);
      final k = Planner.plan('kk5', 'umCentral', sun(13, 0))
          .firstWhere((j) => j.legs.length == 1 && j.legs.first.route == 'T815');
      expect(legStopIds(k.legs.single).first, 'kk5');
      expect(legStopIds(k.legs.single).last, 'umCentral');
      expect(legStopIds(k.legs.single).length, lessThan(8));
    });
  });

  group('one trip per bus', () {
    test('leave now lists each first bus once', () {
      for (final from in ['kk13', 'rcKK13']) {
        for (var m = 0; m < 60; m += 7) {
          final buses = firstBuses(
              Planner.planTrip(from, 'facultyScience', tue(9, m)));
          expect(buses.toSet().length, buses.length, reason: '$from 9:$m');
          expect(buses, containsAll(['13', 'D']), reason: '$from 9:$m');
        }
      }
    });

    test('arrive by shows D, 13 and T815, latest first, all on time', () {
      for (final h in [10, 11, 12]) {
        final by = tue(h, 0);
        final js = Planner.planTrip('kk13', 'facultyScience', tue(8, 0),
            arriveBy: by);
        final buses = firstBuses(js);
        expect(buses, containsAll(['13', 'D', 'T815']), reason: '$h:00');
        expect(buses.toSet().length, buses.length);
        DateTime? previous;
        for (final j in js) {
          final leave = j.walkFrom?.startTime ?? j.legs.first.startTime;
          final walk = j.walkTo;
          final arrive = walk != null
              ? walk.startTime.add(Duration(minutes: walk.minutes))
              : j.legs.last.startTime
                  .add(Duration(minutes: j.legs.last.rideMin));
          expect(arrive.isAfter(by), isFalse);
          if (previous != null) expect(leave.isAfter(previous), isFalse);
          previous = leave;
        }
      }
    });
  });

  test('every published T815 run matches the stop list and moves forward', () {
    final t815 = feederRoutes.firstWhere((r) => r.id == 'T815');
    expect(t815.segmentMin!.length, t815.stops.length - 1);
    final runs = publishedRuns['T815']!;
    for (final run in [...runs.weekday, ...runs.weekend]) {
      expect(run.length, t815.stops.length);
      for (var i = 1; i < run.length; i++) {
        expect(run[i], greaterThanOrEqualTo(run[i - 1]));
      }
    }
  });
}
