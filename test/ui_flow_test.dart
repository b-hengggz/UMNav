// UI smoke test: first launch → plan a trip (search runs on its own) →
// results → trip details → save → saved on the Plan home; Buses and About.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/main.dart';
import 'package:umnav/state/app_state.dart';
import 'package:umnav/ui/journey_map.dart';

import 'app_helpers.dart';

void main() {
  testWidgets('first launch → plan → details → save → saved on home',
      (tester) async {
    JourneyMap.tilesEnabled = false; // no network in tests
    addTearDown(() => JourneyMap.tilesEnabled = true);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    resetRootStateForTests();
    // A weekday morning, so shuttles run whatever the real clock says.
    rootStateForTests.setDemo(demoPresets()[1]);
    await tester.pumpWidget(const UmNavApp());
    await tester.pumpAndSettle();
    // First launch: one button, optional home college; no swipe gate.
    expect(find.text('Start planning'), findsOneWidget);
    await tester.tap(find.text('Start planning'));
    await tester.pumpAndSettle();
    expect(find.text('Where to?'), findsOneWidget);
    // Demo clock is hidden from students.
    expect(find.text('Tue 8:15 AM'), findsNothing);

    await pick(tester, 0, 'KK3', 'KK3');
    await pick(tester, 1, 'UM Cen', 'UM Central');
    // Picking both ends ran the search: the form folded into the trip bar.
    expect(find.text('Where to?'), findsNothing);
    expect(find.text('KK3 → UM Central'), findsOneWidget);
    expect(find.text('Shortest route'), findsOneWidget);

    // Card opens the details page: steps and map together.
    await tester.tap(find.text('Shortest route'));
    await tester.pumpAndSettle();
    expect(find.text('Arrive UM Central'), findsOneWidget);
    expect(find.byType(JourneyMap), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Save trip'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);

    // Back to the search: the trip is under Saved and Recent.
    await tester.tap(find.byTooltip('Edit search'));
    await tester.pumpAndSettle();
    expect(find.text('Where to?'), findsOneWidget);
    expect(find.text('KK3 → UM Central'), findsNWidgets(2));

    await tester.tap(find.text('Buses'));
    await tester.pumpAndSettle();
    expect(find.text('Bus AB'), findsOneWidget);
    expect(find.text('LIVE DATA'), findsNothing);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Home college'), findsOneWidget);
    expect(find.text('Demo clock'), findsNothing);
    // Five taps on the version row turn the demo clock on.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Version'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Demo clock'), findsOneWidget);
  });

  testWidgets('home college picked on first launch fills From',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    resetRootStateForTests();
    await tester.pumpWidget(const UmNavApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick your college (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('KK13 (Pendeta Za\'aba)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start planning'));
    await tester.pumpAndSettle();
    expect(rootStateForTests.homeId, 'kk13');
    expect(find.widgetWithText(TextField, 'KK13'), findsOneWidget);
  });

  testWidgets('typing a name without picking takes the best match',
      (tester) async {
    await openApp(tester, demo: 'Tue 8:15 AM');
    await pick(tester, 0, 'KK3', 'KK3');
    await tester.enterText(find.byType(TextField).at(1), 'UM Cen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(rootStateForTests.toId, 'umCentral');
    expect(find.text('Shortest route'), findsOneWidget);
  });
}
