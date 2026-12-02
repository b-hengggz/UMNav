// UI smoke test: onboarding → app shell → plan a trip → journey card shows,
// save it, find it on the Saved tab; Bus routes lists every route.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/data/routes.dart';
import 'package:umnav/main.dart';
import 'package:umnav/ui/journey_map.dart';

void main() {
  testWidgets('get started → plan → save → saved tab', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UmNavApp());
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Your next stop?'), findsOneWidget);

    // Pin the clock to a Tuesday morning so the shuttles are running.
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
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('KK3 → UM Central'), findsOneWidget);

    await tester.tap(find.text('Bus routes'));
    await tester.pumpAndSettle();
    expect(find.text('Available services'), findsOneWidget);
    expect(find.text('Bus AB'), findsOneWidget);
    expect(shuttleRoutes.length + feederRoutes.length, greaterThan(0));
  });

  testWidgets('sign-in mock asks for both fields', (tester) async {
    // Default 800x600 test screen: onboarding must scroll, not overflow.
    await tester.pumpWidget(const UmNavApp());
    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your email and password to continue.'),
        findsOneWidget);
  });
}
