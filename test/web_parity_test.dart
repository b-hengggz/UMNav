// Features ported from the web prototype (retired; removed from the repo): KK full names,
// journey map paths/markers, pressable route cards, Show on map.

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/data/road_shapes.dart';
import 'package:umnav/data/stop_labels.dart';
import 'package:umnav/data/stops.dart';
import 'package:umnav/engine/planner.dart';
import 'package:umnav/state/app_state.dart';
import 'package:umnav/ui/journey_map.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/ui/screens/routes_screen.dart';

final _t = DateTime(2026, 12, 1, 8, 15); // a Tuesday

void main() {
  group('KK full names', () {
    test('labels colleges, leaves other stops alone', () {
      expect(stopLabel('kk1'), 'KK1 (Pertama)');
      expect(stopLabel('kk12'), 'KK12 (Raja Dr. Nazrin Shah)');
      expect(stopLabel('umCentral'), 'UM Central');
      expect(stopLabel('nope'), 'nope');
    });

    test('every KK name points at a real college stop', () {
      for (final id in kkNames.keys) {
        expect(stops[id]?.type, StopType.college, reason: id);
      }
    });
  });

  group('journey map geometry', () {
    test('a leg follows the route between board and alight', () {
      final leg = Leg('AB', 'kk7', 'kk11', 0, 6, _t);
      expect(legStopIds(leg), ['kk7', 'kk10', 'api', 'kk11']);
      final pts = legPoints(leg);
      expect(pts.first, LatLng(stops['kk7']!.lat, stops['kk7']!.lng));
      expect(pts.last, LatLng(stops['kk11']!.lat, stops['kk11']!.lng));
      expect(pts.length, greaterThanOrEqualTo(4));
    });

    test('a loop ridden past its end wraps round to the start', () {
      final leg = Leg('C', 'bangsarSouth', 'pasum', 0, 13, _t);
      expect(legStopIds(leg), [
        'bangsarSouth',
        'facultyEngineering',
        'umCentral',
        'umCentral',
        'pasum',
      ]);
    });

    LatLng at(String id) => LatLng(stops[id]!.lat, stops[id]!.lng);

    test('a leg follows the road shape between its stops', () {
      final leg = Leg('AB', 'kk7', 'api', 0, 4, _t);
      final a = stops['kk7']!, b = stops['kk10']!;
      final shapes = {
        'kk7>kk10': [a.lat, a.lng, 3.13000, 101.65500, b.lat, b.lng],
      };
      final pts = legPoints(leg, shapes: shapes);
      // kk7 -> bend -> kk10 (shared, not repeated) -> api straight
      expect(pts, [
        at('kk7'),
        LatLng(3.13000, 101.65500),
        at('kk10'),
        at('api'),
      ]);
    });

    test('a stop pair with no road shape is drawn straight', () {
      expect(segmentPoints('kk7', 'kk10', shapes: const {}), [
        at('kk7'),
        at('kk10'),
      ]);
    });

    test('every baked road shape starts and ends on its stops', () {
      for (final MapEntry(:key, :value) in roadShapes.entries) {
        final [from, to] = key.split('>');
        final a = stops[from], b = stops[to];
        expect(a, isNotNull, reason: key);
        expect(b, isNotNull, reason: key);
        expect(value.length.isEven && value.length >= 4, isTrue, reason: key);
        expect([value[0], value[1]], [a!.lat, a.lng], reason: key);
        final n = value.length;
        expect([value[n - 2], value[n - 1]], [b!.lat, b.lng], reason: key);
      }
    });

    test('unknown route falls back to a straight line', () {
      final leg = Leg('ZZ', 'kk7', 'kk10', 0, 4, _t);
      expect(legStopIds(leg), ['kk7', 'kk10']);
    });

    test('segments run in travel order: walk, bus legs, walk', () {
      final pairs = [
        ('rcKK10', 'kk1'), // the reported trip: walk, then bus
        ('kk1', 'rcKK10'), // bus, then walk
        ('kk3', 'pantaiPermai'),
      ];
      var sawWalkFirst = false, sawWalkLast = false;
      for (final (from, to) in pairs) {
        for (final j in Planner.planTrip(from, to, DateTime(2026, 12, 1, 9))) {
          final segs = journeySegments(j);
          final walkFirst = j.walkFrom != null && j.walkFrom!.path.length >= 4;
          final walkLast = j.walkTo != null && j.walkTo!.path.length >= 4;
          if (walkFirst) {
            sawWalkFirst = true;
            expect(segs.first.isWalk, isTrue, reason: '$from>$to');
            expect(segs.first.points.first.latitude, j.walkFrom!.path[0]);
          }
          if (walkLast && j.legs.isNotEmpty) {
            sawWalkLast = true;
            expect(segs.last.isWalk, isTrue, reason: '$from>$to');
          }
          final bus = [
            for (final s in segs)
              if (!s.isWalk) s,
          ];
          final legs = [
            for (final l in j.legs)
              if (legPoints(l).length >= 2) l,
          ];
          expect(bus.length, legs.length, reason: '$from>$to');
          for (final (i, l) in legs.indexed) {
            expect(bus[i].points, legPoints(l), reason: '$from>$to leg $i');
          }
        }
      }
      expect(sawWalkFirst, isTrue, reason: 'cover a walk-then-bus trip');
      expect(sawWalkLast, isTrue, reason: 'cover a bus-then-walk trip');
    });

    test('markers: each board stop, then the final stop, numbered', () {
      final j = Planner.plan('kk3', 'pantaiPermai', DateTime(2026, 12, 1, 9));
      expect(j, isNotEmpty);
      final marks = journeyStopMarks(j.first);
      expect(marks.length, j.first.legs.length + 1);
      expect(marks.map((m) => m.number), [
        for (var i = 1; i <= marks.length; i++) i,
      ]);
      // KK3 shares the KK3/4/7 stop, so the trip boards at kk7.
      expect(marks.first.stopId, 'kk7');
      expect(marks.last.stopId, 'pantaiPermai');
    });
  });

  testWidgets('route cards: schedule on the card, tap to expand one at a time',
      (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: RoutesScreen(state: AppState()))),
    );

    // Schedule and status sit on the collapsed card now; no LIVE DATA tag.
    expect(find.textContaining('Every 30 min · 7:30 AM–10 PM · Mon–Fri'),
        findsNWidgets(shuttleRoutes.length));
    expect(find.text('LIVE DATA'), findsNothing);
    expect(find.text('Loop service — returns to its first stop.'), findsNothing);

    await tester.tap(find.text('Bus AB'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('(Kurshiah / Bestari', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Loop service — returns to its first stop.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Bus BA'));
    await tester.pumpAndSettle();
    expect(
      find.text('Loop service — returns to its first stop.'),
      findsOneWidget,
      reason: 'opening BA closes AB',
    );

    await tester.tap(find.text('Bus BA'));
    await tester.pumpAndSettle();
    expect(find.text('Loop service — returns to its first stop.'), findsNothing);
  });

  test('route status follows the timetable rules', () {
    final ab = shuttleRoutes.first;
    final feeder = feederRoutes.first;
    final tue = DateTime(2026, 12, 15, 8, 15); // a Tuesday
    expect(routeStatus(ab, tue), RouteStatus.running);
    expect(routeStatus(ab, DateTime(2026, 12, 15, 13, 0)),
        RouteStatus.lunchBreak);
    expect(routeStatus(ab, DateTime(2026, 12, 13, 10, 0)), // Sunday
        RouteStatus.notToday);
    expect(routeStatus(ab, DateTime(2026, 12, 15, 23, 0)), RouteStatus.ended);
    expect(routeStatus(feeder, DateTime(2026, 12, 13, 10, 0)),
        RouteStatus.running);
  });

  testWidgets('routes search matches KK full names', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: RoutesScreen(state: AppState()))),
    );
    await tester.enterText(find.byType(TextField), 'Pendeta');
    await tester.pumpAndSettle();
    // KK13 is on Route 13 and the T815 feeder.
    expect(find.text('Bus 13'), findsOneWidget);
    expect(find.text('RapidKL T815'), findsOneWidget);
    expect(find.text('Bus AB'), findsNothing);
  });

  testWidgets('journey map draws one line per leg and numbered stops', (
    tester,
  ) async {
    final j = Planner.plan(
      'kk3',
      'pantaiPermai',
      DateTime(2026, 12, 1, 9),
    ).first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: JourneyMap(journey: j, showTiles: false)),
      ),
    );
    await tester.pump();
    final layer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(layer.polylines.length, j.legs.length);
    expect(
      find.text("KK3 / KK4 / KK7 (Kurshiah / Bestari / Za'ba)"),
      findsOneWidget,
    );
    expect(
      find.text('Map tiles unavailable (offline) — route lines still shown.'),
      findsOneWidget,
    );
  });
}
