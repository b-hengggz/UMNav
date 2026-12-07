// Every walk the planner shows follows mapped footpaths: no straight-line
// estimates, and the KK8/KK10 stop to KK10 walk goes straight up the road.

import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/places.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/data/walks.dart';
import 'package:umnav/engine/planner.dart';

void main() {
  final when = DateTime(2026, 12, 1, 9);

  test('KK8/KK10 stop to KK10 is a short walk, not a loop south', () {
    final w = walkPaths['kk10>rcKK10']!;
    expect(w.metres, lessThan(250));
    // never goes south of the stop
    for (var i = 0; i < w.path.length; i += 2) {
      expect(w.path[i], greaterThanOrEqualTo(w.path[0] - 0.0001));
    }
  });

  test('no planned trip uses a straight-line walk', () {
    final ids = [...places.keys, ...stops.keys];
    var walks = 0;
    // every place and stop to a spread of destinations
    for (var i = 0; i < ids.length; i++) {
      for (var k = 1; k <= 3; k++) {
        final to = ids[(i * 7 + k * 31) % ids.length];
        for (final j in Planner.planTrip(ids[i], to, when)) {
          for (final w in [j.walkFrom, j.walkTo]) {
            if (w == null) continue;
            walks++;
            expect(w.estimated, isFalse, reason: '${w.fromId}>${w.toId}');
            expect(w.path.length, greaterThanOrEqualTo(4));
          }
        }
      }
    }
    expect(walks, greaterThan(100));
  });

  test('walk-only trips follow paths both ways', () {
    final there = Planner.planTrip('rcKK10', 'rcKK8', when)
        .firstWhere((j) => j.legs.isEmpty)
        .walkTo!;
    final back = Planner.planTrip('rcKK8', 'rcKK10', when)
        .firstWhere((j) => j.legs.isEmpty)
        .walkTo!;
    expect(there.estimated, isFalse);
    expect(back.estimated, isFalse);
    expect(back.metres, there.metres);
    expect(back.path.first, there.path[there.path.length - 2]);
  });
}
