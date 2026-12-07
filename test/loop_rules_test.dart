// UM loop buses start and end each run at UM Central, and run hourly in the
// evening (official JPPHB schedule). Riders can't stay on past UM Central.

import 'package:flutter_test/flutter_test.dart';
import 'package:umnav/engine/planner.dart';

String legs(Journey j) =>
    j.legs.map((l) => '${l.route}:${l.boardStop}>${l.alightStop}').join(' ');

void main() {
  test('no ride wraps past UM Central: KK1 to KK10 never stays on AB', () {
    final js = Planner.plan('kk1', 'kk10', DateTime(2026, 12, 1, 9));
    expect(js, isNotEmpty);
    for (final j in js) {
      expect(legs(j), isNot('AB:kk1>kk10'));
    }
    // Get off at UM Central and catch the next AB run.
    expect(js.map(legs), contains('AB:kk1>umCentral AB:umCentral>kk10'));
  });

  test('the next run leaves UM Central after the rider gets there', () {
    final j = Planner.plan(
      'kk1',
      'kk10',
      DateTime(2026, 12, 1, 9),
    ).firstWhere((j) => legs(j) == 'AB:kk1>umCentral AB:umCentral>kk10');
    final first = j.legs.first, second = j.legs.last;
    final atCentral = first.startTime.add(Duration(minutes: first.rideMin));
    expect(second.startTime.isAfter(atCentral), isTrue);
    expect(second.startTime.minute % 30, 0); // a :00 or :30 run
  });

  test('evening runs are hourly from 6 PM: 18:05 waits for the 19:00', () {
    final j = Planner.plan('umCentral', 'kk7', DateTime(2026, 12, 1, 18, 5));
    final ab = j.firstWhere((j) => legs(j) == 'AB:umCentral>kk7');
    expect(ab.legs.first.waitMin, 55);
  });

  test('17:20 at UM Central catches the 17:40', () {
    final j = Planner.plan('umCentral', 'kk7', DateTime(2026, 12, 1, 17, 20));
    final ab = j.firstWhere((j) => legs(j) == 'AB:umCentral>kk7');
    expect(ab.legs.first.waitMin, 20);
  });

  test('6:40 PM KK1 to KK10: walk to UM Central for the 7 PM run', () {
    final js = Planner.planTrip('kk1', 'kk10', DateTime(2026, 12, 1, 18, 40));
    expect(js, isNotEmpty);
    final best = js.first;
    expect(best.walkFrom?.toId, 'umCentral');
    expect(best.legs.first.boardStop, 'umCentral');
    expect(best.legs.first.startTime.hour, 19);
    expect(best.legs.first.startTime.minute, 0);
  });
}
