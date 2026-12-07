// UI smoke test: onboarding → app shell → plan a trip → journey card shows,
// save it, find it in Settings; Bus routes lists every route.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/main.dart';
import 'package:umnav/ui/journey_map.dart';

void main() {
  testWidgets('swipe to enter → plan → save → settings tab', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UmNavApp());
    // one bus drives across the hero scene, one rides the slider
    expect(find.byIcon(Icons.directions_bus_filled_rounded), findsNWidgets(2));
    expect(find.image(const AssetImage('assets/logo/um_crest.png')),
        findsOneWidget);

    await swipeToEnter(tester);
    expect(find.text('Your next stop?'), findsOneWidget);

    // Demo clock row (was the floating pill): pick Tuesday morning so the
    // shuttles are running.
    await tester.tap(find.text('Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tue 8:15 AM').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'KK3');
    await tester.pumpAndSettle();
    await tester.tap(find.text('KK3').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'UM Cen');
    await tester.pumpAndSettle();
    await tester.tap(find.text('UM Central').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Find shortest route'));
    await tester.pumpAndSettle();
    expect(find.text('Shortest route'), findsOneWidget);
    expect(find.text('Arrive UM Central'), findsWidgets);

    // Show on map opens the journey map (tiles off: no network in tests).
    JourneyMap.tilesEnabled = false;
    addTearDown(() => JourneyMap.tilesEnabled = true);
    await tester.ensureVisible(find.text('Show on map').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show on map').first);
    await tester.pumpAndSettle();
    expect(find.text('KK3 (Tuanku Kurshiah)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Save trip').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save trip').first);
    await tester.pumpAndSettle();
    // Saved trips now live inside the Settings tab.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('KK3 → UM Central'), findsOneWidget);
    // The dark-theme switch was removed per demo feedback.
    expect(find.text('Dark theme'), findsNothing);

    await tester.tap(find.text('Bus routes'));
    await tester.pumpAndSettle();
    expect(find.text('Available services'), findsOneWidget);
    expect(find.text('Bus AB'), findsOneWidget);
    expect(shuttleRoutes.length + feederRoutes.length, greaterThan(0));
  });

  testWidgets('no sign-in gate — swipe unlocks the app directly',
      (tester) async {
    // The default 800x600 screen puts the slider below the fold where the
    // drag gesture can't reach it; use a phone-sized screen like test one.
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Reset the shared app state: the previous test left it signed in.
    resetRootStateForTests();
    await tester.pumpWidget(const UmNavApp());
    // The sign-in link and mock form are gone (dropped for the hackathon demo).
    expect(find.text('Already have an account? Sign in'), findsNothing);
    await swipeToEnter(tester);
    expect(find.text('Your next stop?'), findsOneWidget);
  });
}

/// Drags the swipe-to-enter thumb fully right like a user unlocking, then
/// waits out the 900ms logo splash before the app opens. No pumps between
/// the moves: a mid-drag pump lets the outer scroll view steal the gesture.
/// Bounded pumps only — the riding bus bobs forever, so pumpAndSettle
/// never settles on the lock screen.
Future<void> swipeToEnter(WidgetTester tester) async {
  // two bus icons exist now (orbit + slider); the slider bus is the lower one
  final bus = find.byIcon(Icons.directions_bus_filled_rounded);
  await tester.ensureVisible(bus.last);
  // bounded: the riding bus bobs forever, pumpAndSettle never settles
  await tester.pump(const Duration(milliseconds: 100));
  // the bus icon is display-only; the drag surface is the thumb pad below it
  final c = tester.getCenter(bus.last);
  final center = Offset(c.dx, c.dy + 18);
  final gesture = await tester.startGesture(center);
  for (var i = 0; i < 9; i++) {
    await gesture.moveBy(const Offset(40, 0));
  }
  await gesture.up();
  await tester.pump(); // unlock registers
  await tester.pump(const Duration(milliseconds: 1000)); // splash plays out
  await tester.pump(const Duration(milliseconds: 300));
}
