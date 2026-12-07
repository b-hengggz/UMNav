// Arrive-by on the Plan screen: "reach Faculty of Engineering by 9:00 AM" on
// the Tue 8:15 AM demo preset shows the latest departure with clock times.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/engine/planner.dart';
import 'package:umnav/main.dart';
import 'package:umnav/state/app_state.dart';
import 'package:umnav/ui/theme.dart';

void main() {
  testWidgets('arrive by 9:00 AM on Tue preset → Leave by headline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const UmNavApp());
    await swipeToEnter(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tue 8:15 AM').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'KK3');
    await tester.pumpAndSettle();
    await tester.tap(find.text('KK3').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Engin');
    await tester.pumpAndSettle();
    // the bus stop is listed ahead of the faculty building (a place)
    await tester.tap(find.text('Faculty of Engineering').first);
    await tester.pumpAndSettle();

    // Leave now is the default; switching suggests the next whole hour,
    // on the preset's day.
    expect(find.byKey(const Key('arriveByTime')), findsNothing);
    await tester.tap(find.text('Arrive by'));
    await tester.pumpAndSettle();
    expect(find.text('Tue 9:00 AM'), findsOneWidget);

    // The chip opens the time picker; confirming keeps 9:00.
    await tester.tap(find.byKey(const Key('arriveByTime')));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Tue 9:00 AM'), findsOneWidget);

    await tester.tap(find.text('Find shortest route'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Latest departure'));
    await tester.pumpAndSettle();

    // Expected answer straight from the engine, on the preset's Tuesday.
    final tue = demoPresets()[1].time!;
    final by = DateTime(tue.year, tue.month, tue.day, 9, 0);
    final expected = Planner.planTrip(
      'kk3',
      'facultyEngineering',
      tue,
      arriveBy: by,
    );
    expect(expected, hasLength(1));
    final j = expected.single;
    final leave = j.walkFrom?.startTime ??
        (j.legs.isEmpty ? j.walkTo!.startTime : j.legs.first.startTime);
    final w = j.walkTo;
    final arrive = w != null
        ? w.startTime.add(Duration(minutes: w.minutes))
        : j.legs.last.startTime.add(Duration(minutes: j.legs.last.rideMin));
    expect(arrive.isAfter(by), isFalse);
    expect(leave.day, by.day);

    expect(find.text('Latest departure'), findsOneWidget);
    expect(find.text('Leave by ${clockOf(leave)}'), findsOneWidget);
    expect(find.text(clockOf(leave)), findsWidgets); // first timeline row
    expect(find.text(clockOf(arrive)), findsOneWidget); // Arrive row
    expect(find.text('Arrive Faculty of Engineering'), findsOneWidget);

    // Back to Leave now: the usual trip-length headline returns. The search
    // card may have scrolled out of the list's build range, so drag back up.
    await tester.dragUntilVisible(
        find.text('Leave now'), find.byType(ListView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Leave by'), findsNothing);
    expect(find.text('Shortest route'), findsOneWidget);
  });

  test('arrive-by time lands on the demo preset day', () {
    final s = AppState();
    final tue = demoPresets()[1];
    s.setDemo(tue);
    s.setArriveBy(const TimeOfDay(hour: 9, minute: 0));
    expect(
      s.arriveBy,
      DateTime(tue.time!.year, tue.time!.month, tue.time!.day, 9, 0),
    );
    // Even an earlier time stays on the preset's day.
    s.setArriveBy(const TimeOfDay(hour: 7, minute: 10));
    expect(s.arriveBy!.day, tue.time!.day);
    s.setArriveBy(null);
    expect(s.arriveBy, isNull);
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
