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
import 'package:umnav/ui/journey_map.dart';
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
      final leg = Leg('AB', 'kk3', 'kk8', 0, 12, _t);
      expect(legStopIds(leg), ['kk3', 'kk4', 'kk7', 'kk8']);
      final pts = legPoints(leg);
      expect(pts.first, LatLng(stops['kk3']!.lat, stops['kk3']!.lng));
      expect(pts.last, LatLng(stops['kk8']!.lat, stops['kk8']!.lng));
      expect(pts.length, greaterThanOrEqualTo(4));
    });

    test('a loop ridden past its end wraps round to the start', () {
      final leg = Leg('C', 'bangsarSouth', 'ktmAngkasapuri', 0, 8, _t);
      expect(legStopIds(leg), [
        'bangsarSouth',
        'umCentral',
        'umCentral',
        'ktmAngkasapuri',
      ]);
    });

    LatLng at(String id) => LatLng(stops[id]!.lat, stops[id]!.lng);

    test('a leg follows the road shape between its stops', () {
      final leg = Leg('AB', 'kk3', 'kk7', 0, 8, _t);
      final a = stops['kk3']!, b = stops['kk4']!;
      final shapes = {
        'kk3>kk4': [a.lat, a.lng, 3.13000, 101.65500, b.lat, b.lng],
      };
      final pts = legPoints(leg, shapes: shapes);
      // kk3 -> bend -> kk4 (shared, not repeated) -> kk7 straight
      expect(pts, [
        at('kk3'),
        LatLng(3.13000, 101.65500),
        at('kk4'),
        at('kk7'),
      ]);
    });

    test('a stop pair with no road shape is drawn straight', () {
      expect(segmentPoints('kk3', 'kk4', shapes: const {}), [
        at('kk3'),
        at('kk4'),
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
      final leg = Leg('ZZ', 'kk3', 'kk8', 0, 4, _t);
      expect(legStopIds(leg), ['kk3', 'kk8']);
    });

    test('markers: each board stop, then the final stop, numbered', () {
      final j = Planner.plan('kk3', 'pantaiPermai', DateTime(2026, 12, 1, 9));
      expect(j, isNotEmpty);
      final marks = journeyStopMarks(j.first);
      expect(marks.length, j.first.legs.length + 1);
      expect(marks.map((m) => m.number), [
        for (var i = 1; i <= marks.length; i++) i,
      ]);
      expect(marks.first.stopId, 'kk3');
      expect(marks.last.stopId, 'pantaiPermai');
    });
  });

  testWidgets('route cards: tap to expand, one open at a time', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: RoutesScreen())),
    );

    expect(find.text('RapidKL · daily'), findsNWidgets(2));
    expect(find.textContaining('Every 30 min'), findsNothing);

    await tester.tap(find.text('Bus AB'));
    await tester.pumpAndSettle();
    expect(find.text('Every 30 min · 07:30 – 22:00'), findsOneWidget);
    expect(
      find.textContaining('(Tuanku Kurshiah)', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Loop service — returns to its first stop.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Bus BA'));
    await tester.pumpAndSettle();
    expect(
      find.text('Every 30 min · 07:30 – 22:00'),
      findsOneWidget,
      reason: 'opening BA closes AB',
    );

    await tester.tap(find.text('Bus BA'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Every 30 min'), findsNothing);
  });

  testWidgets('routes search matches KK full names', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: RoutesScreen())),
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
    expect(find.text('KK3 (Tuanku Kurshiah)'), findsOneWidget);
    expect(
      find.text('Map tiles unavailable (offline) — route lines still shown.'),
      findsOneWidget,
    );
  });
}
