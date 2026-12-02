// 3D journey map: MapLibre with the free OpenFreeMap "liberty" style (no API
// key), tilted with 3D buildings. When it opens, the camera flies in to the
// journey and the route draws itself along the roads, leg by leg, with a
// bus dot at its head. "Replay" runs the animation again.
//
// Used on Android, iOS and web. If the 3D map cannot load (no internet,
// blocked by the page, or a desktop build), journey_map.dart falls back to
// the flat OpenStreetMap map with bundled campus tiles.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/planner.dart';
import 'journey_map.dart' show JourneyStopMark;
import 'theme.dart';

const openFreeMapStyle = 'https://tiles.openfreemap.org/styles/liberty';

/// Tests turn the 3D map off (it needs a real platform view and network).
bool map3dAllowed = true;

/// Platforms the MapLibre plugin supports.
bool get map3dSupported =>
    map3dAllowed &&
    (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// On web, load MapLibre GL JS from the copy shipped in web/maplibre/
/// instead of a CDN, so the map does not depend on one more outside site.
void useBundledMapLibreJs() {
  if (!kIsWeb) return;
  MapLibreMap.webLibrarySource = MapLibreJsSource.urls(
    scriptUrl: Uri.base.resolve('maplibre/maplibre-gl.mjs').toString(),
    styleUrl: Uri.base.resolve('maplibre/maplibre-gl.css').toString(),
  );
}

/// One coloured leg of the journey, already following the roads.
class MapLeg {
  final List<ll.LatLng> points;
  final Color color;
  const MapLeg(this.points, this.color);
}

/// Fractions of the whole route at which each point is reached, so the line
/// draws at a steady speed however the points are spaced.
List<double> routeFractions(List<List<ll.LatLng>> legs) {
  const d = ll.Distance();
  final lengths = <double>[];
  var total = 0.0;
  for (final pts in legs) {
    for (var i = 0; i < pts.length; i++) {
      if (i > 0) total += d(pts[i - 1], pts[i]);
      lengths.add(total);
    }
  }
  return [for (final l in lengths) total == 0 ? 1.0 : l / total];
}

/// The part of [pts] drawn when the animation has reached [upTo] (0..1),
/// where [fractions] gives each point's place along the whole route.
/// Ends with a point between the last reached point and the next one.
List<ll.LatLng> partialLine(
  List<ll.LatLng> pts,
  List<double> fractions,
  double upTo,
) {
  final out = <ll.LatLng>[];
  for (var i = 0; i < pts.length; i++) {
    if (fractions[i] <= upTo) {
      out.add(pts[i]);
      continue;
    }
    if (i > 0 && out.isNotEmpty) {
      final f0 = fractions[i - 1], f1 = fractions[i];
      final t = f1 == f0 ? 1.0 : (upTo - f0) / (f1 - f0);
      final a = pts[i - 1], b = pts[i];
      out.add(
        ll.LatLng(
          a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t,
        ),
      );
    }
    break;
  }
  return out;
}

/// The tilted camera that frames [pts] in a map of [size]: centred on
/// them, zoomed so they fit with some room (Web Mercator, 512 px tiles as
/// MapLibre uses), tilted 55 degrees and turned slightly for depth.
CameraPosition? journeyCamera(List<ll.LatLng> pts, Size size) {
  if (pts.isEmpty) return null;
  double x(double lng) => (lng + 180) / 360;
  double y(double lat) {
    final r = lat * math.pi / 180;
    return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2;
  }

  var s = pts.first.latitude, n = s, w = pts.first.longitude, e = w;
  for (final p in pts) {
    s = math.min(s, p.latitude);
    n = math.max(n, p.latitude);
    w = math.min(w, p.longitude);
    e = math.max(e, p.longitude);
  }
  final dx = (x(e) - x(w)).abs(), dy = (y(s) - y(n)).abs();
  const pad = 48.0;
  final fitW = (size.width - 2 * pad) / (512 * math.max(dx, 1e-9));
  final fitH = (size.height - 2 * pad) / (512 * math.max(dy, 1e-9));
  // Tilting pushes the far edge back, so zoom out a little more.
  final zoom = (math.log(math.min(fitW, fitH)) / math.ln2 - 0.4).clamp(
    12.0,
    16.5,
  );
  return CameraPosition(
    target: LatLng((s + n) / 2, (w + e) / 2),
    zoom: zoom,
    tilt: 55,
    bearing: -20,
  );
}

class JourneyMap3d extends StatefulWidget {
  final List<MapLeg> legs;
  final List<JourneyStopMark> marks;

  /// Called when the 3D map cannot load, so the caller can show the flat map.
  final VoidCallback onFailed;

  const JourneyMap3d({
    super.key,
    required this.legs,
    required this.marks,
    required this.onFailed,
  });

  @override
  State<JourneyMap3d> createState() => _JourneyMap3dState();
}

class _JourneyMap3dState extends State<JourneyMap3d>
    with SingleTickerProviderStateMixin {
  MapLibreMapController? _map;
  Timer? _loadTimeout;
  bool _ready = false;
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 9000),
  )..addListener(_onDrawTick);
  bool _pushing = false;
  late final AnimationController _cam = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addListener(_onCamTick);
  CameraPosition? _camFrom, _camTo;
  bool _movingCam = false;
  bool _following = false;
  int _run = 0;

  late final List<double> _fractions = routeFractions([
    for (final l in widget.legs) l.points,
  ]);

  @override
  void initState() {
    super.initState();
    // No style after this long usually means no internet: fall back.
    _loadTimeout = Timer(const Duration(seconds: 10), () {
      if (!_ready && mounted) widget.onFailed();
    });
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    _draw.dispose();
    _cam.dispose();
    super.dispose();
  }

  List<double> _xy(ll.LatLng p) => [p.longitude, p.latitude];
  String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  List<ll.LatLng> get _allPoints => [
    for (final l in widget.legs) ...l.points,
    for (final m in widget.marks)
      if (Planner.coords(m.stopId) case final s?) ll.LatLng(s.$1, s.$2),
  ];

  Map<String, dynamic> _lineFeature(List<ll.LatLng> pts) => {
    'type': 'Feature',
    'properties': <String, dynamic>{},
    'geometry': pts.length < 2
        ? {'type': 'LineString', 'coordinates': <List<double>>[]}
        : {
            'type': 'LineString',
            'coordinates': [for (final p in pts) _xy(p)],
          },
  };

  Map<String, dynamic> _pointFeature(ll.LatLng p) => {
    'type': 'Feature',
    'properties': <String, dynamic>{},
    'geometry': {'type': 'Point', 'coordinates': _xy(p)},
  };

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null) return;
    _ready = true;
    _loadTimeout?.cancel();

    // Route lines: a faint full preview under each leg, then the drawn part.
    var offset = 0;
    for (final (i, leg) in widget.legs.indexed) {
      final color = _hex(leg.color);
      await map.addGeoJsonSource('preview$i', _lineFeature(leg.points));
      await map.addLineLayer(
        'preview$i',
        'preview$i',
        LineLayerProperties(
          lineColor: color,
          lineWidth: 4,
          lineOpacity: 0.25,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await map.addGeoJsonSource('leg$i', _lineFeature(const []));
      await map.addLineLayer(
        'leg$i',
        'leg$i',
        LineLayerProperties(
          lineColor: color,
          lineWidth: 6,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      offset += leg.points.length;
    }
    assert(offset == _fractions.length);

    // Numbered stops.
    await map.addGeoJsonSource('stops', {
      'type': 'FeatureCollection',
      'features': [
        for (final m in widget.marks)
          if (Planner.coords(m.stopId) case final s?)
            {
              'type': 'Feature',
              'properties': {'n': '${m.number}', 'color': _hex(m.color)},
              'geometry': {
                'type': 'Point',
                'coordinates': [s.$2, s.$1],
              },
            },
      ],
    });
    await map.addCircleLayer(
      'stops',
      'stop-dots',
      const CircleLayerProperties(
        circleRadius: 12,
        circleColor: ['get', 'color'],
        circleStrokeColor: '#ffffff',
        circleStrokeWidth: 3,
      ),
      enableInteraction: false,
    );
    await map.addSymbolLayer(
      'stops',
      'stop-numbers',
      const SymbolLayerProperties(
        textField: ['get', 'n'],
        textSize: 12,
        textColor: '#ffffff',
        textFont: ['Noto Sans Regular'],
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
      enableInteraction: false,
    );

    // Bus dot at the head of the line.
    final first = widget.legs.isEmpty ? null : widget.legs.first.points.first;
    await map.addGeoJsonSource(
      'bus',
      first == null
          ? {'type': 'FeatureCollection', 'features': <dynamic>[]}
          : _pointFeature(first),
    );
    await map.addCircleLayer(
      'bus',
      'bus-dot',
      const CircleLayerProperties(
        circleRadius: 7,
        circleColor: '#12315c',
        circleStrokeColor: '#ffffff',
        circleStrokeWidth: 3,
      ),
      enableInteraction: false,
    );

    await _play();
  }

  /// The camera that rides along with the bus while the route draws.
  static CameraPosition _followCamera(ll.LatLng p) => CameraPosition(
    target: LatLng(p.latitude, p.longitude),
    zoom: 15.6,
    tilt: 60,
    bearing: -20,
  );

  /// Fly in to the journey (tilted overview), swoop down to the first stop,
  /// ride along with the bus as the route draws itself, then pull back out
  /// to the whole journey. The camera is moved frame by frame here (rather
  /// than with animateCamera) so it looks the same on Android, iOS and web.
  Future<void> _play() async {
    final map = _map;
    if (map == null || !mounted) return;
    final run = ++_run; // a newer Replay cancels this one
    _draw.stop();
    _cam.stop();
    _draw.value = 0;
    _following = false;
    await _pushFrame(0);
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final size = box != null && box.hasSize ? box.size : const Size(400, 600);
    final overview = journeyCamera(_allPoints, size);
    final firstPoint = widget.legs.isEmpty
        ? null
        : widget.legs.first.points.first;
    if (overview == null || firstPoint == null) return;

    await _flyTo(overview, const Duration(milliseconds: 1800));
    if (run != _run || !mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (run != _run || !mounted) return;
    await _flyTo(_followCamera(firstPoint), const Duration(milliseconds: 1400));
    if (run != _run || !mounted) return;

    _following = true;
    await _draw.forward(from: 0);
    _following = false;
    if (run != _run || !mounted) return;
    await _pushFrame(1);
    await _flyTo(overview, const Duration(milliseconds: 1600));
  }

  /// Animates the camera from where it is to [to].
  Future<void> _flyTo(CameraPosition to, Duration d) async {
    final map = _map;
    if (map == null) return;
    _camFrom = map.cameraPosition ?? _startCamera;
    _camTo = to;
    _cam.duration = d;
    await _cam.forward(from: 0);
    // Frames are dropped while the map is busy: always land exactly.
    await map.moveCamera(CameraUpdate.newCameraPosition(to));
  }

  void _onCamTick() {
    final map = _map, from = _camFrom, to = _camTo;
    if (map == null || from == null || to == null || _movingCam) return;
    _movingCam = true;
    final t = Curves.easeInOutCubic.transform(_cam.value);
    double lerp(double a, double b) => a + (b - a) * t;
    map
        .moveCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(
                lerp(from.target.latitude, to.target.latitude),
                lerp(from.target.longitude, to.target.longitude),
              ),
              zoom: lerp(from.zoom, to.zoom),
              tilt: lerp(from.tilt, to.tilt),
              bearing: lerp(from.bearing, to.bearing),
            ),
          ),
        )
        .whenComplete(() => _movingCam = false);
  }

  void _onDrawTick() {
    if (_pushing) return; // drop frames while the map catches up
    _pushing = true;
    _pushFrame(Curves.easeInOutSine.transform(_draw.value)).whenComplete(() {
      _pushing = false;
    });
  }

  Future<void> _pushFrame(double t) async {
    final map = _map;
    if (map == null || !_ready) return;
    var offset = 0;
    ll.LatLng? head;
    for (final (i, leg) in widget.legs.indexed) {
      final f = _fractions.sublist(offset, offset + leg.points.length);
      offset += leg.points.length;
      final part = partialLine(leg.points, f, t);
      if (part.isNotEmpty) head = part.last;
      await map.setGeoJsonSource('leg$i', _lineFeature(part));
    }
    if (head != null) {
      await map.setGeoJsonSource('bus', _pointFeature(head));
      if (_following) {
        await map.moveCamera(
          CameraUpdate.newCameraPosition(_followCamera(head)),
        );
      }
    }
  }

  /// Where the map starts: the whole campus area, flat, before flying in.
  static const _startCamera = CameraPosition(
    target: LatLng(3.1209, 101.656),
    zoom: 13,
  );

  @override
  Widget build(BuildContext context) => _buildMap();

  Widget _buildMap() {
    return Stack(
      children: [
        MapLibreMap(
          styleString: openFreeMapStyle,
          initialCameraPosition: _startCamera,
          onMapCreated: (c) => _map = c,
          onStyleLoadedCallback: _onStyleLoaded,
          compassEnabled: false,
          trackCameraPosition: true,
          rotateGesturesEnabled: true,
          tiltGesturesEnabled: true,
        ),
        Positioned(
          right: 12,
          top: 12,
          child: FilledButton.tonalIcon(
            onPressed: _play,
            icon: const Icon(Icons.replay, size: 18),
            label: const Text('Replay'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.card,
              foregroundColor: AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
