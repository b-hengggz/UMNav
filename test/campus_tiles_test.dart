// Bundled campus map tiles: the map can show the street map offline.

import 'dart:io';
import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/data/bundled_tiles.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/ui/campus_tiles.dart';

int _tileX(double lng, int z) => ((lng + 180) / 360 * (1 << z)).floor();
int _tileY(double lat, int z) {
  final t = tan(lat * pi / 180);
  final asinh = log(t + sqrt(t * t + 1));
  return ((1 - asinh / pi) / 2 * (1 << z)).floor();
}

void main() {
  test('a campus tile is served from the bundle, others are not', () {
    final r = bundledTileRanges[16]!;
    expect(
      bundledTileAsset(TileCoordinates(r[0], r[2], 16)),
      'assets/tiles/16_${r[0]}_${r[2]}.png',
    );
    expect(bundledTileAsset(TileCoordinates(r[1] + 1, r[2], 16)), isNull);
    expect(bundledTileAsset(TileCoordinates(r[0], r[2], 17)), isNull);
  });

  test('every bundled tile file exists', () {
    for (final MapEntry(key: z, value: r) in bundledTileRanges.entries) {
      for (var x = r[0]; x <= r[1]; x++) {
        for (var y = r[2]; y <= r[3]; y++) {
          final path = bundledTileAsset(TileCoordinates(x, y, z))!;
          expect(File(path).existsSync(), isTrue, reason: path);
        }
      }
    }
  });

  test('every stop sits on a bundled tile at every bundled zoom', () {
    for (final s in stops.values) {
      for (final z in bundledTileRanges.keys) {
        final c = TileCoordinates(_tileX(s.lng, z), _tileY(s.lat, z), z);
        expect(bundledTileAsset(c), isNotNull, reason: '${s.id} z$z');
      }
    }
  });
}
