// Arrive-by on the Plan screen: "reach Faculty of Engineering by 9:00 AM" on
// the Tue 8:15 AM demo preset shows the latest departure with clock times.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/engine/planner.dart';
import 'package:umnav/state/app_state.dart';
import 'package:umnav/ui/theme.dart';

import 'app_helpers.dart';

void main() {
  testWidgets('arrive by 9:00 AM on Tue preset → Leave by headline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openApp(tester, demo: 'Tue 8:15 AM');

    await pick(tester, 0, 'KK3', 'KK3');
    await tester.tap(find.text('Arrive by'));
    await tester.pumpAndSettle();
    expect(find.text('Tue 9:00 AM'), findsOneWidget);
    await tester.tap(find.byKey(const Key('arriveByTime')));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Tue 9:00 AM'), findsOneWidget);

    // Picking the destination runs the arrive-by search.
    await pick(tester, 1, 'Engin', 'Faculty of Engineering');
    expect(find.text('Latest departure'), findsOneWidget);

    // Expected answer straight from the engine, on the preset's Tuesday.
    final tue = demoPresets()[1].time!;
    final by = DateTime(tue.year, tue.month, tue.day, 9, 0);
    final expected = Planner.planTrip(
      'kk3',
      'facultyEngineering',
      tue,
      arriveBy: by,
    );
    expect(expected.length, greaterThan(1)); // one trip per bus
    final j = expected.first;
    final leave = j.walkFrom?.startTime ??
        (j.legs.isEmpty ? j.walkTo!.startTime : j.legs.first.startTime);
    final w = j.walkTo;
    final arrive = w != null
        ? w.startTime.add(Duration(minutes: w.minutes))
        : j.legs.last.startTime.add(Duration(minutes: j.legs.last.rideMin));
    expect(arrive.isAfter(by), isFalse);
    expect(leave.day, by.day);

    expect(find.text('Leave by ${clockOf(leave)}'), findsOneWidget);
    expect(find.text('Arrive ${clockOf(arrive)}'), findsOneWidget);

    // Details page: the timeline with clock times.
    await tester.tap(find.text('Latest departure'));
    await tester.pumpAndSettle();
    expect(find.text(clockOf(leave)), findsWidgets); // first timeline row
    expect(find.text(clockOf(arrive)), findsOneWidget); // Arrive row
    expect(find.text('Arrive Faculty of Engineering'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // Back to Leave now: the usual trip-length headline returns.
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

