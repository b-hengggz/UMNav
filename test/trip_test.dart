// planTrip acceptance (CONTRACT.md §2): door-to-door trips to campus places.

import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/places.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/data/walks.dart';
import 'package:umnav/engine/planner.dart';

final tue0815 = DateTime(2026, 12, 1, 8, 15); // a Tuesday

void main() {
  test('KK10 to Padang C rides a shuttle, then walks to the field', () {
    final trips = Planner.planTrip('kk10', 'padangC', tue0815);
    expect(trips, isNotEmpty);
    final best = trips.first;
    expect(best.legs, isNotEmpty);
    expect(best.walkFrom, isNull); // starts at a stop
    final w = best.walkTo!;
    expect(w.toId, 'padangC');
    expect(w.fromId, best.legs.last.alightStop);
    expect(w.steps.last, contains('Padang C'));
    expect(w.path.length, greaterThanOrEqualTo(4));
    // total = ride part + the walk
    final last = best.legs.last;
    final arrive = last.startTime
        .add(Duration(minutes: last.rideMin + w.minutes));
    expect(arrive.difference(tue0815).inMinutes, best.totalMin);
  });

  test('place to place adds a walk at both ends', () {
    final trips = Planner.planTrip('rcKK10', 'fLaw', tue0815);
    final bus = trips.where((j) => j.legs.isNotEmpty).first;
    expect(bus.walkFrom!.fromId, 'rcKK10');
    expect(bus.walkFrom!.toId, bus.legs.first.boardStop);
    expect(bus.walkTo!.toId, 'fLaw');
    expect(bus.legs.first.startTime.isBefore(tue0815), isFalse);
  });

  test('neighbouring places get a walk-only trip first', () {
    final trips = Planner.planTrip('libMain', 'perdanasiswa', tue0815);
    expect(trips.first.legs, isEmpty);
    expect(trips.first.walkTo!.toId, 'perdanasiswa');
    expect(trips.first.totalMin, trips.first.walkTo!.minutes);
  });

  test('results are ranked by door-to-door minutes', () {
    final trips = Planner.planTrip('rcKK8', 'ummc', tue0815);
    for (var i = 1; i < trips.length; i++) {
      expect(trips[i].totalMin, greaterThanOrEqualTo(trips[i - 1].totalMin));
    }
  });

  test('arrive by: walk ends no later than the deadline', () {
    final by = DateTime(2026, 12, 1, 9, 0);
    final trips =
        Planner.planTrip('kk10', 'padangC', tue0815, arriveBy: by);
    expect(trips, isNotEmpty); // the latest departure of each bus
    for (final j in trips) {
      final w = j.walkTo!;
      expect(w.toId, 'padangC');
      expect(w.startTime.add(Duration(minutes: w.minutes)).isAfter(by),
          isFalse);
    }
  });

  test('stop to stop: bus options match plan(), no walks added', () {
    final a = Planner.planTrip('kk10', 'kk12', tue0815)
        .where((j) => j.legs.isNotEmpty)
        .toList();
    final b = Planner.plan('kk10', 'kk12', tue0815);
    expect(a.first.totalMin, b.first.totalMin);
    expect(a.first.walkFrom, isNull);
    expect(a.first.walkTo, isNull);
  });

  test('unknown ids give no trips', () {
    expect(Planner.planTrip('nowhere', 'kk1', tue0815), isEmpty);
    expect(Planner.planTrip('kk1', 'kk1', tue0815), isEmpty);
  });

  test('baked walks join real places and stops', () {
    expect(walkPaths, isNotEmpty);
    for (final key in walkPaths.keys) {
      final ends = key.split('>');
      final ids = {...stops.keys, ...places.keys};
      expect(ids.containsAll(ends), isTrue, reason: key);
      expect(walkPaths[key]!.steps, isNotEmpty, reason: key);
    }
  });
}
