import 'package:dreamloom/ui/build/build_sheet.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/cloud_save.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Every screen on small, tall, tablet and landscape-sized windows, at
/// font scales up to 2x and with bold text, in a late-game state with
/// numbers near 1e300. A RenderFlex overflow throws and fails the test.
void main() {
  int ms(DateTime t) => t.millisecondsSinceEpoch;

  /// The Isles, everything huge, every list full.
  GameState huge({bool scientific = false}) {
    var g = quietGame(dreamlight: 9.87e299).copyWith(
      town: Towns.isles,
      stars: 987654321,
      shards: 2147483647,
      moonstones: 1234567890,
      totalEarned: 1.0e300,
      dawnCount: 9999,
      installMs: ms(appStart.subtract(const Duration(days: 400))),
      jarStars: 60,
      jarPoints: 24,
      collection: {
        for (final s in Collections.sets) ...s.dreams.take(4).map((d) => d.id),
      },
      cards: {
        for (final l in Towns.allLooms)
          l.id: CardState(rarity: l.id.length % 4, level: 4, copies: 9999),
      },
      lucid: LucidState(
        nextMs: ms(appStart.add(const Duration(seconds: 1))),
        endMs: ms(appStart.add(const Duration(seconds: 50))),
      ),
      commissions: [
        Commission(
          seq: 3,
          town: Towns.isles,
          loom: 7,
          kind: CommissionKind.produce,
          target: 7.7e298,
          durationMs: 360000,
          reward: const Reward(
            stars: 3,
            shards: 6,
            cards: 3,
            cardRarity: Rarity.legendary,
          ),
          acceptedMs: ms(appStart),
          progress: 1.2e298,
        ),
      ],
      looms: [
        for (var i = 0; i < 8; i++)
          LoomState(level: 99999, hasHelper: i.isEven),
      ],
      invite: quietGame().invite.copyWith(
        myCode: 'DREAM-ABCDEFGHJK',
        appliedCode: 'DREAM-7K2QWXYZ',
        friendsQualified: 999,
        friendsRewarded: 999,
      ),
    );
    g = g.copyWith(settings: g.settings.copyWith(scientific: scientific));
    return Engine.addBoost(g, appStart, 5);
  }

  Future<void> scrollAll(WidgetTester tester, AppHarness h) async {
    final list = AppHarness.pageList;
    if (list.evaluate().isNotEmpty) {
      await tester.drag(list.last, const Offset(0, -4000));
      await h.settle(tester, frames: 2);
    }
  }

  Future<void> close(WidgetTester tester, AppHarness h) async {
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester);
  }

  const sizes = <(String, Size)>[
    ('small phone', Size(320, 568)),
    ('tall phone', Size(412, 915)),
    ('tablet', Size(800, 1280)),
    ('landscape tablet', Size(1280, 800)),
    ('landscape phone window', Size(915, 412)),
    ('unfolded foldable', Size(884, 1104)),
  ];
  const scales = [1.0, 1.3, 1.5, 2.0];

  for (final (name, size) in sizes) {
    for (final s in scales) {
      final label =
          '$name ${size.width.toInt()}x${size.height.toInt()} '
          'at ${s}x font';

      testWidgets('tabs and the town, $label', (tester) async {
        final h = AppHarness(save: huge(scientific: s == 1.3));
        await h.pump(
          tester,
          width: size.width,
          height: size.height,
          textScale: s,
        );
        expect(tester.takeException(), isNull, reason: 'home');
        await scrollAll(tester, h);
        for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop', 'Town']) {
          await h.openTab(tester, tab);
          await scrollAll(tester, h);
          expect(tester.takeException(), isNull, reason: tab);
        }
      });

      testWidgets('sheets, screens and pop-ups, $label', (tester) async {
        final h = AppHarness(
          save: huge(scientific: s == 1.5),
          cloud: FakeCloudSave(),
        );
        await h.pump(
          tester,
          width: size.width,
          height: size.height,
          textScale: s,
        );
        for (final tooltip in ['Settings']) {
          await tester.tap(find.byTooltip(tooltip));
          await h.settle(tester);
          await scrollAll(tester, h);
          expect(tester.takeException(), isNull, reason: tooltip);
          await close(tester, h);
        }
        await tester.tap(find.byTooltip('Journal'));
        await h.settle(tester);
        expect(tester.takeException(), isNull, reason: 'journal');
        for (final tile in [
          'journal-missions',
          'journal-achievements',
          'journal-collections',
          'journal-cards',
          'journal-friends',
        ]) {
          await h.tap(tester, tile);
          await scrollAll(tester, h);
          expect(tester.takeException(), isNull, reason: tile);
          await close(tester, h);
        }
        await h.tap(tester, 'journal-tree');
        await h.tap(tester, 'node-inc_starlit');
        await h.settle(tester);
        expect(tester.takeException(), isNull, reason: 'skill sheet');
        expect(find.byKey(const Key('skill-buy')).hitTestable(), findsOne);
        await close(tester, h);
        await tester.pageBack();
        await h.settle(tester);
        await close(tester, h);
        // Welcome back, then the chest, then the nightmare bonus.
        h.clock.advance(const Duration(hours: 5));
        h.c.onResume();
        await h.settle(tester);
        expect(find.byKey(const Key('welcome-back')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'welcome back');
        expect(find.byKey(const Key('collect-x2')).hitTestable(), findsOne);
        // On a new day someone tells their dream first (1.8).
        var dreams = 0;
        Future<void> told() async {
          expect(tester.takeException(), isNull, reason: 'diary');
          final sweet = find.byKey(const Key('diary-close'));
          if (sweet.evaluate().isEmpty) return;
          dreams++;
          await tester.tap(sweet);
          await h.settle(tester);
        }

        await tester.tap(find.byKey(const Key('collect')));
        await h.settle(tester);
        await told();
        h.clock.advance(const Duration(days: 1));
        h.c.onResume();
        await h.settle(tester);
        if (find.byKey(const Key('collect')).evaluate().isNotEmpty) {
          await tester.tap(find.byKey(const Key('collect')));
          await h.settle(tester);
        }
        // One card at a time, each after something to do (1.9).
        await h.playSteps(tester);
        expect(find.byKey(const Key('chest')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'chest');
        expect(find.byKey(const Key('claim-chest')).hitTestable(), findsOne);
        h.c.dismissChest();
        await h.settle(tester);
        await h.playSteps(tester);
        await told();
        expect(dreams, greaterThan(0));
      });

      testWidgets('event screen and a building’s sheet, $label', (
        tester,
      ) async {
        final h = AppHarness(save: huge());
        await h.pump(
          tester,
          width: size.width,
          height: size.height,
          textScale: s,
        );
        h.c.setEventPreview(true);
        await h.settle(tester);
        await h.openEvent(tester);
        expect(find.byKey(const Key('event-screen')), findsOneWidget);
        await scrollAll(tester, h);
        expect(tester.takeException(), isNull, reason: 'event');
        await tester.pageBack();
        await h.settle(tester);
        await tester.binding.handlePopRoute();
        await h.settle(tester);
        await h.openTab(tester, 'Build');
        final plan = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('plan-tap-'),
        );
        for (var i = 0; i < 20 && plan.evaluate().isEmpty; i++) {
          await tester.drag(AppHarness.pageList.last, const Offset(0, -200));
          await h.settle(tester, frames: 1);
        }
        await h.scrollTo(tester, plan.first);
        await tester.tap(plan.first);
        await h.settle(tester);
        expect(tester.takeException(), isNull, reason: 'building sheet');
        expect(find.byKey(const Key('build-sheet')), findsOne);
        final build = find.descendant(
          of: find.byKey(const Key('build-sheet')),
          matching: find.byType(BuildButton),
        );
        await tester.ensureVisible(build);
        await h.settle(tester);
        expect(build.hitTestable(), findsOne);
      });
    }
  }

  for (final s in [1.5, 2.0]) {
    testWidgets('bold text at ${s}x on a small phone', (tester) async {
      final h = AppHarness(save: huge(), cloud: FakeCloudSave());
      await h.pump(
        tester,
        width: 320,
        height: 568,
        textScale: s,
        boldText: true,
      );
      for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop']) {
        await h.openTab(tester, tab);
        await scrollAll(tester, h);
        expect(tester.takeException(), isNull, reason: tab);
      }
      for (final tooltip in ['Settings', 'Journal']) {
        await tester.tap(find.byTooltip(tooltip));
        await h.settle(tester);
        await scrollAll(tester, h);
        expect(tester.takeException(), isNull, reason: tooltip);
        await close(tester, h);
      }
    });
  }

  testWidgets('nightmare bonus pop-up at 2x on a small phone', (tester) async {
    final g = huge().copyWith(
      nightmareLeft: 10,
      // Past the first half hour (no offers before).
      stats: const Stats(playSeconds: 3600),
    );
    final h = AppHarness(save: g);
    await h.pump(tester, width: 320, height: 568, textScale: 2);
    // A tick: the price tags find their places on this screen.
    await h.play(tester, const Duration(milliseconds: 300));
    await h.tapMap(tester, 'moment_${MomentView.nightmareSeq}');
    await h.settle(tester);
    // The offer has the mission's place.
    expect(find.byKey(const Key('goal-card')), findsNothing);
    expect(find.byKey(const Key('offer-nightmare')), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('offer-yes')).hitTestable(), findsOne);
  });

  testWidgets('a new player at 2x on a small phone', (tester) async {
    final h = AppHarness();
    await h.pump(tester, width: 320, height: 568, textScale: 2);
    expect(find.byKey(const Key('guide-finger')), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('guide-skip')).hitTestable(), findsOne);
    // The story, after the first loom's dream.
    h.c.tapWell();
    await h.play(tester, const Duration(seconds: 5));
    h.c.tapLoom(0);
    await h.play(tester, const Duration(seconds: 8));
    expect(find.byKey(const Key('intro-story')), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('intro-skip')).hitTestable(), findsOne);
    await h.skipIntro(tester);
    expect(tester.takeException(), isNull);
  });
}
