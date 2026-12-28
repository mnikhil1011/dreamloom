import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/game/engine/events.dart';
import 'package:dreamloom/game/model/content_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../home/round19_test.dart' show veteran;
import '../world/world_test_utils.dart';

/// QA (2.0): a main event ended while the player was away, 28 billion
/// doubloons were gone, and nothing said that they had become dreamlight.
void main() {
  setUpAll(loadFonts);

  Future<AppHarness> back(
    WidgetTester tester, {
    int goals = 6,
    int daysLater = 0,
    bool spent = false,
  }) async {
    final e = GameEvents.edition(2);
    final before = DateTime.fromMillisecondsSinceEpoch(e.endMs - 3600 * 1000);
    expect(EventRules.active(before)?.id, e.id);
    final g = veteran();
    final h = AppHarness(
      save: g.copyWith(
        lastSeenMs: before.millisecondsSinceEpoch,
        event: EventProgress(
          id: e.id,
          currency: spent ? 0 : 5000,
          earned: goals == 0 ? 10 : e.goals[goals - 1].target,
          goalsReached: goals,
          looms: [
            EventLoom(level: spent ? 0 : 1),
            for (var i = 1; i < e.looms.length; i++) const EventLoom(),
          ],
          lastMs: before.millisecondsSinceEpoch,
        ),
      ),
      now: before.add(Duration(hours: 9, days: daysLater)),
    );
    await h.pump(tester);
    await h.play(tester, const Duration(seconds: 2));
    expect(h.game.week.last?.currency ?? h.game.event!.currency, 0);
    return h;
  }

  List<Reveal> over(AppHarness h) => [
    for (final r in h.container.read(gameProvider).reveals)
      if (r.title.endsWith('is over!')) r,
  ];

  testWidgets('an event that ended says what its currency became', (
    tester,
  ) async {
    final h = await back(tester);
    final said = over(h).single;
    expect(said.title, '${GameEvents.edition(2).name} is over!');
    expect(said.detail, contains('18 min of dreamlight'));
    await h.play(tester, const Duration(seconds: 2));
    expect(over(h).length, lessThanOrEqualTo(1), reason: 'said once');
  });

  testWidgets('also when the next event is already on', (tester) async {
    final h = await back(tester, daysLater: 4);
    expect(h.game.event!.id, isNot(GameEvents.edition(2).id));
    expect(over(h), hasLength(1));
  });

  testWidgets('no word when nothing came of it', (tester) async {
    final h = await back(tester, goals: 0);
    expect(over(h), isEmpty);
  });

  testWidgets('no word when it was all spent', (tester) async {
    expect(over(await back(tester, spent: true)), isEmpty);
  });
}
