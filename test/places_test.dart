import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/places.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/data/walks.dart';

void main() {
  test('every place points at a real stop', () {
    for (final p in places.values) {
      expect(stops.containsKey(p.nearestStop), isTrue, reason: p.id);
      expect(p.walkMin, greaterThan(0), reason: p.id);
    }
  });

  test('search hint matches the footpath walk the planner uses', () {
    // e.g. Padang C: "8 min walk from KK1", same as the trip's walk leg.
    for (final p in places.values) {
      final w = walkPaths['${p.id}>${p.nearestStop}'];
      if (w == null) continue;
      expect(p.walkMin, w.minutes, reason: p.id);
    }
    final padang = places['padangC']!;
    expect(padang.walkMin,
        walkPaths['padangC>${padang.nearestStop}']!.minutes);
  });

  test('places sit around UM campus', () {
    for (final p in places.values) {
      expect(p.lat, inInclusiveRange(3.10, 3.14), reason: p.id);
      expect(p.lng, inInclusiveRange(101.63, 101.68), reason: p.id);
    }
  });

  test('all 13 residential colleges are listed', () {
    final kks = places.values
        .where((p) => p.category == PlaceCategory.college)
        .map((p) => p.name.split(' ').first)
        .toSet();
    for (var i = 1; i <= 13; i++) {
      expect(kks, contains('KK$i'));
    }
  });
}
