// 3D journey map: the route-drawing animation maths.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:umnav/ui/journey_map_3d.dart';

void main() {
  final a = LatLng(3.120, 101.650);
  final b = LatLng(3.121, 101.650);
  final c = LatLng(3.123, 101.650);

  test('route fractions grow with distance across legs', () {
    final f = routeFractions([
      [a, b],
      [b, c],
    ]);
    expect(f.first, 0);
    expect(f.last, 1);
    expect(f[1], closeTo(1 / 3, 0.01));
    expect(f[2], f[1]); // the join is reached once
  });

  test('partial line stops part way along a segment', () {
    final f = routeFractions([
      [a, b, c],
    ]);
    expect(partialLine([a, b, c], f, 0).toSet(), {a});
    final half = partialLine([a, b, c], f, f[1] + (1 - f[1]) / 2);
    expect(half.length, 3);
    expect(half[2].latitude, closeTo(3.122, 1e-6));
    expect(partialLine([a, b, c], f, 1), [a, b, c]);
  });

  test('a leg not reached yet draws nothing', () {
    final f = routeFractions([
      [a, b],
      [b, c],
    ]);
    expect(partialLine([b, c], f.sublist(2), 0.1), isEmpty);
  });
}
