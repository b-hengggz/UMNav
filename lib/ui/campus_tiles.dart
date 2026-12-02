// Map tiles for the journey map: the campus area comes from tiles bundled
// in assets/tiles (tools/fetch_campus_tiles.py), so the street map shows
// with no internet; anywhere else is fetched from the OSM tile server.

import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../data/bundled_tiles.dart';

/// Asset path of the bundled tile at [c], or null if it is not bundled.
String? bundledTileAsset(
  TileCoordinates c, {
  Map<int, List<int>> ranges = bundledTileRanges,
}) {
  final r = ranges[c.z];
  if (r == null) return null;
  if (c.x < r[0] || c.x > r[1] || c.y < r[2] || c.y > r[3]) return null;
  return 'assets/tiles/${c.z}_${c.x}_${c.y}.png';
}

/// Bundled tile where there is one, network tile everywhere else.
class CampusTileProvider extends NetworkTileProvider {
  CampusTileProvider() : super(silenceExceptions: false);

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    final asset = bundledTileAsset(coordinates);
    if (asset != null) return AssetImage(asset);
    return super.getImageWithCancelLoadingSupport(
      coordinates,
      options,
      cancelLoading,
    );
  }
}
