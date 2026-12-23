import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA 1.5 playtest: late in the game the Dawn tab read "+1407819865511
/// moonstones" and "New bonus: +27141066877836%", while every other number
/// is shortened (853B).
void main() {
  final longNumber = RegExp(r'\d{6,}');

  List<String> longTexts() => [
    for (final t in find.byWidgetPredicate((w) => w is Text).evaluate())
      if ((t.widget as Text).data case final String s
          when longNumber.hasMatch(s))
        s,
  ];

  testWidgets('late numbers are shortened on Dawn and its question', (
    tester,
  ) async {
    final h = AppHarness(
      save: quietGame().copyWith(
        moonstones: 853000000000,
        shards: 5000000,
        dawnCount: 83,
        totalEarned: 1e33,
      ),
    );
    await h.pump(tester, height: 2400);
    await h.openTab(tester, 'Dawn');
    expect(find.byKey(const Key('dawn-gain')), findsOneWidget);
    expect(find.textContaining('New bonus: +'), findsOneWidget);
    expect(longTexts(), isEmpty, reason: 'Dawn tab');
    await tester.tap(find.byKey(const Key('dawn-button')));
    await h.settle(tester);
    expect(find.textContaining('You’ll gain'), findsOneWidget);
    expect(longTexts(), isEmpty, reason: 'the question before Dawn');
  });
}
