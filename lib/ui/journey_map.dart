// Journey map (web: js/map.js + #map-panel). OpenStreetMap tiles via
// flutter_map, one polyline per leg in that route's colour (colours always
// come from the data), numbered stop markers, camera fitted to the journey.
// Lines follow the roads using shapes baked into data/road_shapes.dart
// (tools/fetch_road_shapes.py), so they need no network; a stop pair with
// no shape is drawn straight.
// On Android, iOS and web the map is the animated 3D one in
// journey_map_3d.dart; this flat OpenStreetMap map is the fallback.
// Campus tiles are bundled with the app (ui/campus_tiles.dart), so the street
// map shows offline too. If other tiles fail to load, the lines and markers
// still show, with a note under the map.

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/road_shapes.dart';
import '../data/stop_labels.dart';
import '../data/stops.dart';
import '../engine/planner.dart';
import 'campus_tiles.dart';
import 'journey_map_3d.dart';
import 'theme.dart';
import 'widgets.dart';

/// UM campus fallback centre (same as the web map).
const umCampusCentre = LatLng(3.1209, 101.656);

/// The ordered stops a leg rides through, from its board stop to its alight
/// stop, so the line follows the route rather than cutting across. Loop
/// routes ridden past their last listed stop wrap round to the start.
List<String> legStopIds(Leg leg) {
  final board = leg.boardStop;
  if (board == null) return [leg.alightStop];
  final seq = findRoute(leg.route)?.stops ?? const <String>[];
  final start = seq.indexOf(board);
  final end = seq.indexOf(leg.alightStop);
  if (start == -1 || end == -1) return [board, leg.alightStop];
  if (end >= start) return seq.sublist(start, end + 1);
  return [...seq.sublist(start), ...seq.sublist(0, end + 1)];
}

/// Points from stop [from] to stop [to]: the road shape when there is one,
/// otherwise a straight line. Empty if either stop has no coordinates.
List<LatLng> segmentPoints(
  String from,
  String to, {
  Map<String, List<double>> shapes = roadShapes,
}) {
  final a = stops[from], b = stops[to];
  if (a == null || b == null) return const [];
  if (from == to) return [LatLng(a.lat, a.lng)];
  final flat = shapes['$from>$to'];
  if (flat == null || flat.length < 4 || flat.length.isOdd) {
    return [LatLng(a.lat, a.lng), LatLng(b.lat, b.lng)];
  }
  return [
    for (var i = 0; i < flat.length; i += 2) LatLng(flat[i], flat[i + 1]),
  ];
}

/// Polyline points for one leg, following the roads between its stops
/// (stops without coordinates are skipped).
List<LatLng> legPoints(
  Leg leg, {
  Map<String, List<double>> shapes = roadShapes,
}) {
  final ids = [
    for (final id in legStopIds(leg))
      if (stops.containsKey(id)) id,
  ];
  if (ids.length == 1) {
    final s = stops[ids.first]!;
    return [LatLng(s.lat, s.lng)];
  }
  final pts = <LatLng>[];
  for (var i = 0; i + 1 < ids.length; i++) {
    final seg = segmentPoints(ids[i], ids[i + 1], shapes: shapes);
    // consecutive segments share their joining stop
    pts.addAll(
      pts.isNotEmpty && seg.isNotEmpty && seg.first == pts.last
          ? seg.skip(1)
          : seg,
    );
  }
  return pts;
}

/// One numbered marker per stop the rider acts at: each leg's board stop,
/// then the final alight stop. Colour is the leg's route colour.
class JourneyStopMark {
  final int number;
  final String stopId;
  final Color color;
  const JourneyStopMark(this.number, this.stopId, this.color);
}

/// Colour of walk lines and of the start/end place markers.
const walkColor = Color(0xFF5B6B80);

/// One drawn piece of a journey: a walk or a bus leg.
class JourneySegment {
  final List<LatLng> points;
  final Color color;
  final bool isWalk;
  const JourneySegment(this.points, this.color, {this.isWalk = false});
}

/// The journey's lines in the order the rider travels them: the walk to the
/// first stop, each bus leg, then the walk to the destination. Pieces with
/// fewer than two points are left out.
List<JourneySegment> journeySegments(Journey j) {
  List<LatLng>? walk(Walk? w) => w != null && w.path.length >= 4
      ? [
          for (var i = 0; i + 1 < w.path.length; i += 2)
            LatLng(w.path[i], w.path[i + 1]),
        ]
      : null;
  return [
    if (walk(j.walkFrom) case final pts?)
      JourneySegment(pts, walkColor, isWalk: true),
    for (final leg in j.legs)
      if (legPoints(leg) case final pts when pts.length >= 2)
        JourneySegment(pts, _routeColor(leg.route)),
    if (walk(j.walkTo) case final pts?)
      JourneySegment(pts, walkColor, isWalk: true),
  ];
}

List<JourneyStopMark> journeyStopMarks(Journey j) {
  final marks = <JourneyStopMark>[];
  if (j.walkFrom case final w?) {
    marks.add(JourneyStopMark(1, w.fromId, walkColor));
  }
  for (final leg in j.legs) {
    final board = leg.boardStop;
    if (board != null) {
      marks.add(
        JourneyStopMark(marks.length + 1, board, _routeColor(leg.route)),
      );
    }
  }
  if (j.legs.isNotEmpty) {
    final last = j.legs.last;
    marks.add(
      JourneyStopMark(
        marks.length + 1,
        last.alightStop,
        _routeColor(last.route),
      ),
    );
  }
  if (j.walkTo case final w?) {
    if (j.legs.isEmpty) marks.add(JourneyStopMark(1, w.fromId, walkColor));
    marks.add(JourneyStopMark(marks.length + 1, w.toId, walkColor));
  }
  return marks;
}

Color _routeColor(String routeId) {
  final r = findRoute(routeId);
  return r == null ? AppColors.accent : hexColor(r.color);
}

/// Full-screen map for one journey, opened from "Show on map".
class JourneyMapPage extends StatelessWidget {
  final Journey journey;
  final String fromId;
  final String toId;

  const JourneyMapPage({
    super.key,
    required this.journey,
    required this.fromId,
    required this.toId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '${stopName(fromId)} → ${stopName(toId)}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxWidth),
          child: JourneyMap(journey: journey),
        ),
      ),
    );
  }
}

class JourneyMap extends StatefulWidget {
  /// Widget tests have no network: they switch tiles off here.
  static bool tilesEnabled = true;

  final Journey journey;
  final bool? showTiles; // null = follow [tilesEnabled]
  const JourneyMap({super.key, required this.journey, this.showTiles});

  @override
  State<JourneyMap> createState() => _JourneyMapState();
}

class _JourneyMapState extends State<JourneyMap> {
  bool _offline = false;
  bool _map3dFailed = false;
  final _tileProvider = CampusTileProvider();

  bool get _tiles => widget.showTiles ?? JourneyMap.tilesEnabled;

  @override
  Widget build(BuildContext context) {
    final j = widget.journey;
    // In travel order, so the 3D map draws them one after another:
    // walk to the first stop, each bus leg, then the walk to the destination.
    final lines = [
      for (final seg in journeySegments(j))
        seg.isWalk
            ? Polyline(
                points: seg.points,
                color: walkColor,
                strokeWidth: 4,
                pattern: StrokePattern.dotted(),
              )
            : Polyline(
                points: seg.points,
                color: seg.color.withValues(alpha: 0.85),
                strokeWidth: 5,
              ),
    ];
    final marks = journeyStopMarks(j);
    final allPoints = [
      for (final l in lines) ...l.points,
      for (final m in marks)
        if (Planner.coords(m.stopId) case final s?) LatLng(s.$1, s.$2),
    ];

    if (_tiles && map3dSupported && !_map3dFailed) {
      return Column(
        children: [
          Expanded(
            child: JourneyMap3d(
              legs: [for (final l in lines) MapLeg(l.points, l.color)],
              marks: marks,
              onFailed: () => setState(() => _map3dFailed = true),
            ),
          ),
          _Legend(marks: marks),
        ],
      );
    }

    final fit = allPoints.length >= 2
        ? CameraFit.coordinates(
            coordinates: allPoints,
            padding: const EdgeInsets.all(36),
            maxZoom: 16,
          )
        : null;

    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              initialCenter: allPoints.length == 1
                  ? allPoints.first
                  : umCampusCentre,
              initialZoom: 14,
              initialCameraFit: fit,
              backgroundColor: const Color(0xFFE8EEF5),
            ),
            children: [
              if (_tiles)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'my.umnav.umnav',
                  tileProvider: _tileProvider,
                  // Bundled campus tiles stop at zoom 16; closer in, they are
                  // scaled up so the map still works offline.
                  maxNativeZoom: 16,
                  maxZoom: 19,
                  errorTileCallback: (tile, error, stack) {
                    if (!_offline && mounted) setState(() => _offline = true);
                  },
                ),
              PolylineLayer(polylines: lines),
              MarkerLayer(
                markers: [
                  for (final m in marks)
                    if (Planner.coords(m.stopId) case final s?)
                      Marker(
                        point: LatLng(s.$1, s.$2),
                        width: 26,
                        height: 26,
                        child: _StopMarker(mark: m),
                      ),
                ],
              ),
              if (_tiles)
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                ),
            ],
          ),
        ),
        if (_offline || !_tiles)
          Container(
            width: double.infinity,
            color: AppColors.card,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              _tiles
                  ? 'Offline: showing the saved campus map. '
                        'Areas further out need internet.'
                  : 'Map tiles unavailable (offline) — route lines still shown.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.textDim),
            ),
          ),
        _Legend(marks: marks),
      ],
    );
  }
}

class _StopMarker extends StatelessWidget {
  final JourneyStopMark mark;
  const _StopMarker({required this.mark});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Stop ${mark.number}: ${stopLabel(mark.stopId)}',
    triggerMode: TooltipTriggerMode.tap,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: mark.color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x4012315C), blurRadius: 4)],
      ),
      child: Text(
        '${mark.number}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    ),
  );
}

/// Numbered stop list under the map, so the markers read without tapping.
class _Legend extends StatelessWidget {
  final List<JourneyStopMark> marks;
  const _Legend({required this.marks});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: AppColors.card,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    padding: EdgeInsets.fromLTRB(
      16,
      12,
      16,
      12 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final m in marks)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: m.color,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${m.number}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    stopLabel(m.stopId),
                    style: const TextStyle(fontSize: 14, color: AppColors.navy),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
