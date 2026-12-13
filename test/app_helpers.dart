// Shared steps for the app-level widget tests.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/main.dart';
import 'package:umnav/state/app_state.dart';
import 'package:umnav/ui/journey_map.dart';

/// Phone-sized screen, fresh state, app pumped and past the first-launch
/// screen. [demo] picks a demo clock preset ("Tue 8:15 AM").
Future<void> openApp(WidgetTester tester, {String? demo}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  resetRootStateForTests();
  JourneyMap.tilesEnabled = false; // no network in tests
  addTearDown(() => JourneyMap.tilesEnabled = true);
  if (demo != null) {
    rootStateForTests
      ..demoMode = true
      ..setDemo(demoPresets().firstWhere((p) => p.label == demo));
  }
  await tester.pumpWidget(const UmNavApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Start planning'));
  await tester.pumpAndSettle();
}

/// Types [query] in stop field [field] (0 = From, 1 = To) and taps [name].
Future<void> pick(WidgetTester t, int field, String query, String name) async {
  await t.enterText(find.byType(TextField).at(field), query);
  await t.pumpAndSettle();
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}
