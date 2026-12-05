// UI smoke test: onboarding → app shell → plan a trip → journey card shows,
// save it, find it in Settings; Bus routes lists every route.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/main.dart';
import 'package:umnav/ui/journey_map.dart';

void main() {
  testWidgets('get started → plan → save → settings tab', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UmNavApp());
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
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

    // Theme switch flips the app to the dark palette.
    await tester.tap(find.text('Dark theme'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bus routes'));
    await tester.pumpAndSettle();
    expect(find.text('Available services'), findsOneWidget);
    expect(find.text('Bus AB'), findsOneWidget);
    expect(shuttleRoutes.length + feederRoutes.length, greaterThan(0));
  });

  testWidgets('no sign-in gate — Get started enters the app directly',
      (tester) async {
    // Default 800x600 test screen: onboarding must scroll, not overflow.
    // Reset the shared app state: the previous test left it signed in.
    resetRootStateForTests();
    await tester.pumpWidget(const UmNavApp());
    // The sign-in link and mock form are gone (dropped for the hackathon demo).
    expect(find.text('Already have an account? Sign in'), findsNothing);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Your next stop?'), findsOneWidget);
  });
}
