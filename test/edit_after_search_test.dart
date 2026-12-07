// Editing FROM or TO while results are showing must not crash the Plan
// page (it used to show a red "Unexpected null value" screen).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/main.dart';
import 'package:umnav/state/app_state.dart';

Future<void> _pick(WidgetTester t, int field, String q, String name) async {
  await t.enterText(find.byType(TextField).at(field), q);
  await t.pumpAndSettle();
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('typing in a field after a search keeps the page alive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UmNavApp());
    await swipeToEnter(tester);
    await tester.pumpAndSettle();

    await _pick(tester, 0, 'KK10', 'KK8 / KK10 / FSKTM');
    await _pick(tester, 1, 'Padang', 'Padang C');
    await tester.tap(find.text('Find shortest route'));
    await tester.pumpAndSettle();
    expect(find.text('New search'), findsOneWidget);

    // Start typing a new destination: the old results go, no crash.
    await tester.enterText(find.byType(TextField).at(1), 'Padang');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('New search'), findsNothing);
    expect(find.text('Your next stop?'), findsOneWidget);
    // What was typed stays in the field.
    expect(find.widgetWithText(TextField, 'Padang'), findsOneWidget);

    // Same for the start field.
    await tester.tap(find.text('Padang C').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find shortest route'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'KK');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('New search'), findsNothing);
  });

  test('swapping with results showing re-plans the swapped trip', () {
    final s = AppState()
      ..setFrom('kk10')
      ..setTo('padangC')
      ..search();
    s.swap();
    expect(s.fromId, 'padangC');
    expect(s.results, isNotNull);
    expect(s.recent.first.fromId, 'padangC');
  });

}

/// Drags the swipe-to-enter thumb fully right like a user unlocking, then
/// waits out the 900ms logo splash before the app opens. No pumps between
/// the moves: a mid-drag pump lets the outer scroll view steal the gesture.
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
