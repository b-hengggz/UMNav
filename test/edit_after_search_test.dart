// Editing FROM or TO after a search must not crash the Plan page (it used
// to show a red "Unexpected null value" screen), and swapping re-plans.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umnav/state/app_state.dart';

import 'app_helpers.dart';

void main() {
  testWidgets('editing a field after a search keeps the page alive', (
    tester,
  ) async {
    await openApp(tester, demo: 'Tue 8:15 AM');

    await pick(tester, 0, 'KK10', 'KK8 / KK10 / FSKTM');
    await pick(tester, 1, 'Padang', 'Padang C');
    expect(find.byTooltip('Edit search'), findsOneWidget);

    // Back to the search form, then type a new destination: no crash,
    // the old results go and what was typed stays.
    await tester.tap(find.byTooltip('Edit search'));
    await tester.pumpAndSettle();
    expect(find.text('Show routes'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'Padang');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Show routes'), findsNothing);
    expect(find.text('Where to?'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Padang'), findsOneWidget);

    // Picking again runs a new search.
    await tester.tap(find.text('Padang C').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit search'), findsOneWidget);

    // Same for the start field.
    await tester.tap(find.byTooltip('Edit search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'KK');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Edit search'), findsNothing);
  });

  test('swapping re-plans the swapped trip', () {
    final s = AppState()
      ..setFrom('kk10')
      ..setTo('padangC');
    expect(s.results, isNotNull, reason: 'second end runs the search');
    s.swap();
    expect(s.fromId, 'padangC');
    expect(s.results, isNotNull);
    expect(s.recent.first.fromId, 'padangC');
  });
}
