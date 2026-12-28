import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// The content screens at 320 and 360 dp, at normal and 1.5x font size,
/// with a busy late-game state. A RenderFlex overflow throws, which fails
/// the test.
void main() {
  const widths = [320.0, 360.0];
  const scales = [1.0, 1.5];
  int ms(DateTime t) => t.millisecondsSinceEpoch;

  /// Harbour, mid-game: long numbers, cards, missions, a commission, a
  /// running lucid bonus, sets half found.
  GameState rich() {
    var g = quietGame(dreamlight: 4.56e27).copyWith(
      town: Towns.harbour,
      stars: 12345,
      shards: 98765,
      moonstones: 987,
      totalEarned: 9.9e40,
      dawnCount: 40,
      installMs: ms(appStart.subtract(const Duration(days: 9))),
      skills: {'inc_warm', 'auto_shift', 'luc_fingers', 'dawn_song'},
      jarStars: 44,
      jarPoints: 12,
      collection: {
        for (final s in Collections.sets) ...s.dreams.take(3).map((d) => d.id),
      },
      cards: {
        for (final l in Towns.allLooms.take(14))
          l.id: CardState(rarity: l.id.length % 4, level: 4, copies: 99),
      },
      lucid: LucidState(
        nextMs: ms(appStart.add(const Duration(minutes: 9))),
        endMs: ms(appStart.add(const Duration(seconds: 50))),
      ),
      commissions: [
        Commission(
          seq: 3,
          town: Towns.harbour,
          loom: 7,
          kind: CommissionKind.produce,
          target: 7.7e26,
          durationMs: 360000,
          reward: const Reward(
            stars: 3,
            shards: 6,
            cards: 3,
            cardRarity: Rarity.legendary,
          ),
          acceptedMs: ms(appStart),
          progress: 1.2e26,
        ),
      ],
      looms: [
        for (var i = 0; i < 8; i++)
          LoomState(level: 150 + i * 30, hasHelper: i.isEven),
      ],
    );
    return Engine.addBoost(g, appStart, 5);
  }

  Future<void> closeSheet(WidgetTester tester, AppHarness h) async {
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester);
  }

  Future<void> scrollAll(WidgetTester tester, AppHarness h) async {
    final list = AppHarness.pageList;
    if (list.evaluate().isNotEmpty) {
      await tester.drag(list.last, const Offset(0, -3000));
      await h.settle(tester, frames: 2);
    }
  }

  for (final w in widths) {
    for (final s in scales) {
      final label = '${w.toInt()} dp at ${s}x font';

      testWidgets('home overlay and tabs, $label', (tester) async {
        final h = AppHarness(save: rich());
        await h.pump(tester, width: w, textScale: s);
        expect(find.byKey(const Key('goal-card')), findsOneWidget);
        expect(find.byKey(const Key('lucid-chip')), findsOneWidget);
        expect(find.byKey(const Key('tide-gauge')), findsOneWidget);
        await scrollAll(tester, h);
        for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop']) {
          await h.openTab(tester, tab);
          if (tab == 'Upgrades') {
            await h.scrollTo(tester, find.byKey(const Key('commission-0')));
            expect(find.byKey(const Key('commission-0')), findsOneWidget);
          }
          await scrollAll(tester, h);
          expect(tester.takeException(), isNull, reason: tab);
        }
      });

      testWidgets('Journal and its sheets, $label', (tester) async {
        final h = AppHarness(save: rich());
        await h.pump(tester, width: w, textScale: s);
        await tester.tap(find.byTooltip('Journal'));
        await h.settle(tester);
        expect(tester.takeException(), isNull, reason: 'journal');
        for (final tile in [
          'journal-missions',
          'journal-achievements',
          'journal-collections',
          'journal-cards',
        ]) {
          await h.tap(tester, tile);
          await scrollAll(tester, h);
          expect(tester.takeException(), isNull, reason: tile);
          await closeSheet(tester, h);
        }
        await h.tap(tester, 'journal-tree');
        expect(find.byKey(const Key('moon-tree')), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('tree-scroll')),
          const Offset(0, 3000),
        );
        await h.settle(tester, frames: 2);
        await tester.tap(find.byKey(const Key('node-inc_starlit')));
        await h.settle(tester);
        expect(tester.takeException(), isNull, reason: 'moon tree');
      });

      testWidgets('event screen, $label', (tester) async {
        final h = AppHarness(save: rich());
        await h.pump(tester, width: w, textScale: s);
        h.c.setEventPreview(true);
        await h.settle(tester);
        await h.openEvent(tester);
        expect(find.byKey(const Key('event-screen')), findsOneWidget);
        await scrollAll(tester, h);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
