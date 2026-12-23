import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The content systems on screen: Journal, missions, achievements, Moon
/// Tree, helper cards, Dawn town choice, commissions, lucid moments, high
/// tide, the dream jar, events, the Morning Murmur and badges.
void main() {
  int ms(DateTime t) => t.millisecondsSinceEpoch;
  Finder key(String k) => find.byKey(Key(k));

  /// After the first Dawn, with shards to spend.
  GameState afterDawn({int shards = 100}) =>
      quietGame().copyWith(dawnCount: 1, shards: shards);

  Future<void> openJournalTile(
    WidgetTester tester,
    AppHarness h,
    String tile,
  ) async {
    await tester.tap(find.byTooltip('Journal'));
    await h.settle(tester);
    await h.tap(tester, tile);
  }

  void reducedMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// Marks daily mission [i] as finished.
  void finishDaily(AppHarness h, int i) {
    final b = h.game.missions;
    final daily = [...b.daily];
    daily[i] = daily[i].copyWith(progress: daily[i].target);
    h.c.debugSetGame(
      h.game.copyWith(missions: b.copyWith(daily: List.unmodifiable(daily))),
    );
  }

  group('Journal and missions', () {
    testWidgets('missions are set on start and listed by tab', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(h.game.missions.daily, hasLength(MissionPool.dailyCount));
      expect(h.game.missions.weekly, hasLength(MissionPool.weeklyCount));
      await openJournalTile(tester, h, 'journal-missions');
      for (var i = 0; i < MissionPool.dailyCount; i++) {
        expect(key('daily-mission-$i'), findsOneWidget);
      }
      expect(
        find.text(MissionRules.describe(h.game.missions.daily.first)),
        findsOneWidget,
      );
      expect(find.textContaining('New daily missions in'), findsOneWidget);
      await tester.tap(find.text('Weekly'));
      await h.settle(tester);
      expect(key('weekly-mission-0'), findsOneWidget);
      expect(find.textContaining('New weekly missions in'), findsOneWidget);
    });

    testWidgets('a finished mission badges the Journal and can be claimed', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      // The first loom's achievement is already waiting.
      final base = Engine.claimableAchievements(h.game).length;
      expect(
        find.descendant(of: key('journal'), matching: find.text('$base')),
        findsOneWidget,
      );
      finishDaily(h, 0);
      await h.settle(tester);
      expect(
        find.descendant(of: key('journal'), matching: find.text('${base + 1}')),
        findsOneWidget,
      );
      final reward = MissionRules.reward(h.game, h.game.missions.daily[0]);
      await openJournalTile(tester, h, 'journal-missions');
      final stars = h.game.stars;
      final shards = h.game.shards;
      await h.tap(tester, 'daily-claim-0');
      expect(h.game.missions.daily[0].claimed, isTrue);
      expect(h.game.stars, stars + reward.stars);
      expect(h.game.shards, shards + reward.shards);
      expect(h.audio.played, contains(Sfx.purchase));
      expect(h.analytics.named(ContentEvents.missionClaim), isNotEmpty);
      expect(h.saveService.saves, greaterThan(0));
    });

    testWidgets('an unfinished mission cannot be claimed', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-missions');
      final b = tester.widget<PopButton>(key('daily-claim-0'));
      expect(b.onPressed, isNull);
    });

    testWidgets('missions refresh on resume after midnight', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final day = h.game.missions.day;
      await h.c.onPause();
      h.clock.advance(const Duration(days: 1));
      h.c.onResume();
      await h.settle(tester);
      expect(h.game.missions.day, day + 1);
    });
  });

  group('achievements', () {
    testWidgets('grouped by category, with filters', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-achievements');
      expect(
        tester.widget<Text>(key('ach-summary')).data,
        '0 of ${AchievementRules.shownCount(h.game)} done',
      );
      expect(key('ach-cat-looms'), findsOneWidget);
      // A ladder shows one rung at a time.
      expect(key('ach-levels_2'), findsNothing);
      await h.tap(tester, 'ach-filter-ready');
      expect(key('ach-own_flying'), findsOneWidget);
      await h.tap(tester, 'ach-filter-done');
      expect(find.text('None yet.'), findsOneWidget);
    });

    testWidgets('claim all claims every finished one', (tester) async {
      final g = quietGame().withLoom(1, const LoomState(level: 1));
      final h = AppHarness(save: g);
      await h.pump(tester);
      final ready = Engine.claimableAchievements(h.game).length;
      expect(ready, greaterThan(1));
      await openJournalTile(tester, h, 'journal-achievements');
      await h.tap(tester, 'ach-claim-all');
      expect(h.game.claimedAchievements, hasLength(ready));
      expect(Engine.claimableAchievements(h.game), isEmpty);
    });
  });

  group('Moon Tree', () {
    testWidgets('opens from the Dawn tab and shows the shards', (tester) async {
      final h = AppHarness(save: afterDawn(shards: 42));
      await h.pump(tester);
      await h.openTab(tester, 'Dawn');
      await h.tap(tester, 'open-tree');
      expect(key('moon-tree'), findsOneWidget);
      expect(tester.widget<Text>(key('tree-shards')).data, '42');
      expect(
        tester.widget<Text>(key('tree-summary')).data,
        startsWith('0 of ${MoonTree.nodes.length} grown'),
      );
    });

    testWidgets('buying a node: detail sheet, shards spent, celebration', (
      tester,
    ) async {
      final h = AppHarness(save: afterDawn(shards: 100));
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-tree');
      await tester.tap(key('node-inc_warm'));
      await h.settle(tester);
      expect(key('skill-detail'), findsOneWidget);
      expect(find.text('+25% income everywhere'), findsWidgets);
      await tester.tap(key('skill-buy'));
      await h.settle(tester);
      expect(h.game.skills, contains('inc_warm'));
      expect(h.game.shards, 100 - MoonTree.byId['inc_warm']!.cost);
      expect(h.audio.played.last, Sfx.milestone);
      expect(h.analytics.named(ContentEvents.skillBuy), hasLength(1));
      expect(key('skill-detail'), findsNothing);
    });

    testWidgets('locked and too-expensive nodes cannot be bought', (
      tester,
    ) async {
      final h = AppHarness(save: afterDawn(shards: 5));
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-tree');
      await tester.tap(key('node-inc_warm'));
      await h.settle(tester);
      expect(find.textContaining('more shards'), findsOneWidget);
      expect(tester.widget<PopButton>(key('skill-buy')).onPressed, isNull);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
      await tester.tap(key('node-inc_village'));
      await h.settle(tester);
      expect(find.textContaining('Grow Warm threads first'), findsOneWidget);
      expect(h.game.skills, isEmpty);
    });

    testWidgets('before the first Dawn the tree is closed', (tester) async {
      final h = AppHarness(save: quietGame().copyWith(shards: 50));
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-tree');
      expect(find.textContaining('opens after your first Dawn'), findsWidgets);
      await tester.tap(key('node-inc_warm'));
      await h.settle(tester);
      expect(tester.widget<PopButton>(key('skill-buy')).onPressed, isNull);
    });

    testWidgets('a buyable node badges the Journal', (tester) async {
      final h = AppHarness(save: afterDawn(shards: 100));
      await h.pump(tester);
      final badge = find.descendant(
        of: key('journal'),
        matching: find.byType(Badge),
      );
      expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
    });
  });

  group('helper cards', () {
    GameState carded({int copies = 5, int level = 1, int rarity = 0}) =>
        quietGame().copyWith(
          cards: {
            'flying': CardState(rarity: rarity, level: level, copies: copies),
          },
        );

    testWidgets('the Helpers tab shows rarity, level and copies', (
      tester,
    ) async {
      final h = AppHarness(save: carded(copies: 1));
      await h.pump(tester);
      await h.openTab(tester, 'Keepers');
      expect(find.text('COMMON'), findsOneWidget);
      expect(tester.widget<Text>(key('card-level-0')).data, 'Lv 1');
      expect(
        tester.widget<Text>(key('card-copies-0')).data,
        startsWith('1/2 copies'),
      );
      expect(key('card-up-0'), findsNothing);
    });

    testWidgets('level up spends copies and badges the tab', (tester) async {
      final h = AppHarness(save: carded(copies: 5));
      await h.pump(tester);
      expect(
        find.descendant(of: key('nav'), matching: find.text('1')),
        findsOneWidget,
      );
      await h.openTab(tester, 'Keepers');
      await h.tap(tester, 'card-up-0');
      final card = h.game.cards['flying']!;
      expect(card.level, 2);
      expect(card.copies, 3);
      expect(h.audio.played.last, Sfx.helper);
      expect(h.analytics.named(ContentEvents.cardLevelUp), hasLength(1));
    });

    testWidgets('at the max level the button promotes', (tester) async {
      final h = AppHarness(
        save: carded(level: Cards.maxLevel[0], copies: Cards.promoteCopies[0]),
      );
      await h.pump(tester);
      await h.openTab(tester, 'Keepers');
      expect(find.text('Promote'), findsOneWidget);
      await h.tap(tester, 'card-up-0');
      expect(h.game.cards['flying']!.rarity, Rarity.rare.index);
      expect(h.audio.played.last, Sfx.milestone);
    });

    testWidgets('the card album lists every town', (tester) async {
      final h = AppHarness(save: carded(copies: 5));
      await h.pump(tester);
      await h.openTab(tester, 'Keepers');
      await h.tap(tester, 'open-album');
      expect(
        find.textContaining('1 of ${Towns.allLooms.length} helpers carded'),
        findsOneWidget,
      );
      expect(key('card-flying'), findsOneWidget);
      await h.tap(tester, 'album-level-flying');
      expect(h.game.cards['flying']!.level, 2);
    });

    testWidgets('a chest card pops a reveal with its rarity', (tester) async {
      final t = appStart;
      final g = Engine.skipTutorial(GameState.initial(ms(t)), t);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.tap(tester, 'claim-chest');
      expect(h.container.read(gameProvider).reveals, isNotEmpty);
      await h.settle(tester, frames: 4);
      expect(key('reveal-card'), findsOneWidget);
      expect(find.textContaining('Common card'), findsOneWidget);
      // It fades away by itself.
      await tester.pump(const Duration(seconds: 4));
      await h.settle(tester, frames: 4);
      expect(key('reveal-card'), findsNothing);
    });
  });

  group('Dawn and towns', () {
    GameState harbourReady() => quietGame().copyWith(
      dawnCount: Towns.harbourUnlockDawns - 1,
      totalEarned: 1e20,
      installMs: ms(appStart.subtract(const Duration(days: 3))),
    );

    testWidgets('the Dawn tab shows shards, towns and twists', (tester) async {
      final g = quietGame().copyWith(
        totalEarned: 1e20,
        lastDawnMs: ms(appStart.subtract(const Duration(minutes: 30))),
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.openTab(tester, 'Dawn');
      expect(
        tester.widget<Text>(key('dawn-shards')).data,
        '${Engine.shardsForDawn(h.game, h.c.now)}',
      );
      expect(find.textContaining('Village x1.5 included'), findsOneWidget);
      await h.scrollTo(tester, key('town-pick-2'));
      expect(key('town-lock-1'), findsOneWidget);
      expect(find.textContaining('Harbour charter'), findsOneWidget);
      expect(find.textContaining('Tides swing income'), findsOneWidget);
      expect(find.textContaining('Winds: each helper'), findsOneWidget);
    });

    testWidgets('Dawn into Harbour City', (tester) async {
      final h = AppHarness(save: harbourReady());
      await h.pump(tester);
      await h.openTab(tester, 'Dawn');
      expect(key('town-lock-1'), findsNothing);
      await h.tap(tester, 'town-pick-1');
      await h.tap(tester, 'dawn-button');
      expect(
        find.textContaining('next night is in Harbour City'),
        findsOneWidget,
      );
      await tester.tap(key('dawn-confirm'));
      await h.settle(tester);
      expect(h.game.town, Towns.harbour);
      expect(h.game.dawnCount, Towns.harbourUnlockDawns);
      expect(h.analytics.named('dawn').last.params['town'], 'harbour');
      await h.openTab(tester, 'Town');
      await h.openCard(tester, 'loom_0');
      expect(
        find.textContaining(Towns.all[1].looms[0].title, findRichText: true),
        findsWidgets,
      );
      await h.openTab(tester, 'Keepers');
      await h.scrollTo(tester, find.text(Towns.all[1].looms[0].helperName));
      expect(find.text(Towns.all[1].looms[0].helperName), findsOneWidget);
    });

    testWidgets('locked towns cannot be picked', (tester) async {
      final g = quietGame().copyWith(totalEarned: 1e20);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.openTab(tester, 'Dawn');
      await h.tap(tester, 'town-pick-1');
      await h.tap(tester, 'dawn-button');
      await tester.tap(key('dawn-confirm'));
      await h.settle(tester);
      expect(h.game.town, Towns.village);
    });
  });

  group('Harbour tide', () {
    DateTime highTide() {
      var t = appStart;
      while (TownRules.tideAt(ms(t)) < 1.7) {
        t = t.add(const Duration(seconds: 10));
      }
      return t;
    }

    testWidgets('the gauge shows the tide and collects the high tide', (
      tester,
    ) async {
      final t = highTide();
      final g = quietGame(now: t)
          .copyWith(town: Towns.harbour)
          .withLoom(0, const LoomState(level: 5));
      final h = AppHarness(save: g);
      h.clock.set(t);
      await h.pump(tester);
      expect(key('tide-gauge'), findsOneWidget);
      expect(
        tester.widget<Text>(key('tide-value')).data,
        startsWith('Tide x1.'),
      );
      final before = h.game.dreamlight;
      await tester.tap(key('high-tide-collect'));
      await h.settle(tester);
      expect(h.game.stats.highTides, 1);
      expect(h.game.dreamlight, greaterThan(before));
      expect(key('high-tide-collect'), findsNothing);
    });

    testWidgets('no gauge in the Village', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(key('tide-gauge'), findsNothing);
    });
  });

  group('lucid moments', () {
    GameState lucidGame() => quietGame().copyWith(
      lucid: LucidState(
        nextMs: ms(appStart.add(const Duration(minutes: 9))),
        visibleUntilMs: ms(appStart.add(const Duration(seconds: 15))),
      ),
    );

    testWidgets('tap the bubble for x7 and a countdown chip', (tester) async {
      final h = AppHarness(save: lucidGame());
      await h.pump(tester);
      expect(key('lucid-bubble'), findsOneWidget);
      await tester.tap(key('lucid-bubble'));
      await h.settle(tester);
      expect(Engine.lucidActive(h.game, h.c.now), isTrue);
      expect(key('lucid-bubble'), findsNothing);
      expect(find.textContaining('x7 LUCID'), findsOneWidget);
      expect(h.game.stats.lucidCaught, 1);
      expect(h.audio.played.last, Sfx.milestone);
      await h.play(tester, const Duration(seconds: 61));
      expect(key('lucid-chip'), findsNothing);
    });

    testWidgets('works with reduced motion', (tester) async {
      reducedMotion(tester);
      final h = AppHarness(save: lucidGame());
      await h.pump(tester, animateScene: true);
      expect(key('lucid-bubble'), findsOneWidget);
      await tester.tap(key('lucid-bubble'));
      await h.settle(tester);
      expect(h.game.stats.lucidCaught, 1);
    });

    testWidgets('the bubble fades when its time is up', (tester) async {
      final h = AppHarness(save: lucidGame());
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 16));
      expect(key('lucid-bubble'), findsNothing);
    });
  });

  group('commissions', () {
    Commission offer({bool accepted = false, double progress = 0}) =>
        Commission(
          seq: 1,
          town: 0,
          loom: 0,
          kind: CommissionKind.produce,
          target: 50,
          durationMs: 360000,
          reward: const Reward(shards: 3, stars: 3, cards: 2),
          acceptedMs: accepted ? ms(appStart) : 0,
          progress: progress,
        );

    testWidgets('accept, then decline', (tester) async {
      final h = AppHarness(save: quietGame().copyWith(commissions: [offer()]));
      await h.pump(tester);
      await h.openTab(tester, 'Upgrades');
      expect(key('commission-0'), findsOneWidget);
      expect(find.text('A dream request'), findsOneWidget);
      await h.tap(tester, 'commission-accept-0');
      expect(h.game.commissions.single.accepted, isTrue);
      expect(key('commission-status-0'), findsOneWidget);
      expect(find.textContaining('left'), findsWidgets);
      await h.tap(tester, 'commission-decline-0');
      expect(h.game.commissions, isEmpty);
      expect(key('commission-next'), findsOneWidget);
    });

    testWidgets('a finished one badges Upgrades and pays on claim', (
      tester,
    ) async {
      final h = AppHarness(
        save: quietGame().copyWith(
          commissions: [offer(accepted: true, progress: 50)],
        ),
      );
      await h.pump(tester);
      expect(
        find.descendant(of: key('nav'), matching: find.text('1')),
        findsOneWidget,
      );
      await h.openTab(tester, 'Upgrades');
      await h.tap(tester, 'commission-claim-0');
      expect(h.game.commissions, isEmpty);
      expect(h.game.shards, 3);
      expect(h.game.stars, 3);
      expect(h.game.cards['flying']?.level, greaterThan(0));
      expect(h.game.stats.commissionsDone, 1);
      expect(h.analytics.named(ContentEvents.commissionClaim), hasLength(1));
      await h.settle(tester, frames: 4);
      expect(key('reveal-card'), findsOneWidget);
    });
  });

  group('rare dreams', () {
    testWidgets('a drop pops a reveal and fills the collection', (
      tester,
    ) async {
      final g = quietGame()
          .withLoom(0, const LoomState(level: 5, hasHelper: true))
          .copyWith(rareNextAt: 50, rareMeter: 49.9);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 1));
      expect(h.game.collection, hasLength(1));
      await h.settle(tester, frames: 4);
      expect(key('reveal-dream'), findsOneWidget);
      await openJournalTile(tester, h, 'journal-collections');
      expect(find.text('1 of 54 rare dreams found'), findsOneWidget);
      final found = key('dream-${h.game.collection.single}');
      await h.scrollTo(tester, found);
      expect(found, findsOneWidget);
    });

    testWidgets('sets show silhouettes and bonuses', (tester) async {
      final set = Collections.sets.first;
      final g = quietGame().copyWith(
        collection: {for (final d in set.dreams) d.id},
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-collections');
      expect(find.text('Set bonus: ${set.bonusText}'), findsOneWidget);
      expect(
        key('dream-${Collections.sets[1].dreams.first.id}-unfound'),
        findsOneWidget,
      );
    });
  });

  group('dream jar', () {
    FakeBilling jarBilling() => FakeBilling(
      prices: const {
        'remove_ads': '₹299',
        'golden_loom': '₹399',
        'stars_80': '₹79',
        'stars_300': '₹249',
        'stars_1100': '₹799',
        'stars_3000': '₹1,999',
        'dream_jar': '₹49',
      },
    );

    testWidgets('below 20 stars it shows its fill and waits', (tester) async {
      final h = AppHarness(
        save: quietGame().copyWith(jarStars: 12),
        billing: jarBilling(),
      );
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.scrollTo(tester, key('dream-jar'));
      expect(
        tester.widget<Text>(key('jar-stars')).data,
        startsWith('12 / ${DreamJar.capacity} stars'),
      );
      expect(find.textContaining('Opens from 20 stars'), findsOneWidget);
      expect(tester.widget<PopButton>(key('buy-dream_jar')).onPressed, isNull);
    });

    testWidgets('from 20 stars it can be bought open', (tester) async {
      final h = AppHarness(
        save: quietGame().copyWith(jarStars: 25),
        billing: jarBilling(),
      );
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.scrollTo(tester, key('dream-jar'));
      // The random card's odds show before the purchase.
      final names = DreamJarRules.cardHelpers(h.game);
      final odds = tester.widget<Text>(key('jar-odds')).data!;
      for (final n in names) {
        expect(odds, contains(n));
      }
      await h.tap(tester, 'buy-dream_jar');
      await h.settle(tester);
      expect(h.billing.bought, ['dream_jar']);
      expect(h.game.stars, 25);
      expect(h.game.jarStars, 0);
      expect(h.game.stats.jarsOpened, 1);
      expect(h.container.read(gameProvider).reveals.first.rarity, Rarity.rare);
    });
  });

  group('events', () {
    testWidgets('no banner outside the event dates', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(key('event-chip'), findsNothing);
    });

    testWidgets('debug preview: banner, screen, looms and a goal', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await openJournalTile(tester, h, 'event-preview');
      expect(h.container.read(gameProvider).eventPreview, isTrue);
      // The next one in the rotation: a Lantern Festival.
      expect(h.game.event?.id, GameEvents.edition(4).id);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
      await h.tap(tester, 'event-chip');
      expect(key('event-screen'), findsOneWidget);
      expect(find.textContaining('lanterns'), findsWidgets);
      expect(key('event-time-left'), findsOneWidget);
      // Tap the first lantern loom and get close to goal 1.
      h.c.debugSetGame(
        h.game.copyWith(
          event: h.game.event!.copyWith(earned: 999, currency: 500),
        ),
      );
      await h.tap(tester, 'event-tap-0');
      await h.play(tester, const Duration(seconds: 3));
      expect(h.game.event!.goalsReached, 1);
      expect(h.game.stars, GameEvents.lanternFestival.goals[0].reward.stars);
      await h.scrollTo(tester, key('event-goal-done-0'));
      expect(key('event-goal-done-0'), findsOneWidget);
      // Buy levels and hire with festival lanterns.
      final level = h.game.event!.looms[0].level;
      await h.tap(tester, 'event-buy-0');
      expect(h.game.event!.looms[0].level, level + 1);
      await h.tap(tester, 'event-hire-0');
      expect(h.game.event!.looms[0].hasHelper, isTrue);
    });

    testWidgets('the preview never reaches the save', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      h.c.setEventPreview(true);
      await h.c.saveNow();
      final saved = decodeSave(h.saveService.text!);
      expect(saved.event, isNull);
      h.c.setEventPreview(false);
      expect(h.game.event, isNull);
    });
  });

  group('Morning Murmur', () {
    testWidgets('shows the headline of the moment', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(key('murmur'), findsOneWidget);
      expect(find.text(Engine.murmur(h.game, h.c.now)), findsOneWidget);
    });

    testWidgets('changes with the clock, instantly under reduced motion', (
      tester,
    ) async {
      reducedMotion(tester);
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final first = Engine.murmur(h.game, h.c.now);
      var t = h.c.now;
      // Find the next slot with a different headline.
      while (Engine.murmur(h.game, t) == first) {
        t = t.add(const Duration(hours: 3));
      }
      h.clock.set(t);
      h.c.debugSetGame(Engine.touch(h.game, t));
      await tester.pump();
      expect(find.text(Engine.murmur(h.game, t)), findsOneWidget);
      expect(find.text(first), findsNothing);
    });

    testWidgets('hidden during the tutorial', (tester) async {
      final h = AppHarness();
      await h.pump(tester);
      expect(key('murmur'), findsNothing);
    });
  });

  group('controller', () {
    testWidgets('ad boosts last longer with Sweet slumber', (tester) async {
      final g = quietGame().copyWith(dawnCount: 1, skills: {'luc_slumber'});
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.c.boostWithAd();
      final hours = Engine.boostRemaining(h.game, h.c.now).inMinutes / 60;
      expect(hours, closeTo(Balance.boostHours * 1.5, 0.02));
    });
  });

  group('more flows', () {
    testWidgets('a lucid catch reveals its helper cards', (tester) async {
      final g = quietGame().copyWith(
        lucid: LucidState(
          nextMs: ms(appStart.add(const Duration(minutes: 9))),
          visibleUntilMs: ms(appStart.add(const Duration(seconds: 15))),
        ),
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      h.c.tapLucid();
      await h.settle(tester, frames: 4);
      expect(h.game.cards, isNotEmpty);
      expect(key('reveal-card'), findsOneWidget);
      expect(h.analytics.named(ContentEvents.lucidTap), hasLength(1));
    });

    testWidgets('a reach-level commission shows levels', (tester) async {
      final c = Commission(
        seq: 2,
        town: 0,
        loom: 0,
        kind: CommissionKind.reachLevel,
        target: 9,
        durationMs: 600000,
        reward: const Reward(shards: 2, cards: 2),
        acceptedMs: ms(appStart),
        progress: 1,
      );
      final h = AppHarness(save: quietGame().copyWith(commissions: [c]));
      await h.pump(tester);
      await h.openTab(tester, 'Upgrades');
      expect(
        tester.widget<Text>(key('commission-status-0')).data,
        startsWith('Lv 1 / 9'),
      );
    });

    testWidgets('opening Journal sections is logged', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await openJournalTile(tester, h, 'journal-cards');
      expect(
        h.analytics.named(ContentEvents.journalOpen).single.params['section'],
        'cards',
      );
    });

    testWidgets('reveals queue up and show one at a time', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final before = h.game;
      h.c.debugSetGame(
        before.copyWith(
          collection: {Collections.allDreams[0].id},
          stats: before.stats.copyWith(rareDrops: 1),
          rareNextAt: 1e12,
        ),
      );
      // A tick sees the changed dream count only through the engine, so
      // drive the controller's reveal path with a real drop instead.
      h.c.debugSetGame(
        h.game.copyWith(
          looms: [
            const LoomState(level: 3, hasHelper: true),
            ...h.game.looms.skip(1),
          ],
          rareNextAt: 10,
          rareMeter: 9.95,
        ),
      );
      await h.play(tester, const Duration(milliseconds: 500));
      final reveals = h.container.read(gameProvider).reveals;
      expect(reveals, isNotEmpty);
      expect(reveals.length, lessThanOrEqualTo(GameController.maxReveals));
    });
  });

  testWidgets('GameIcon falls back for an unknown icon', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: GameIcon('no_such_icon', size: 40)),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(key('icon-fallback'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every new loom has its own icon', (tester) async {
    for (final def in [
      ...Towns.allLooms,
      for (final e in GameEvents.all) ...e.looms,
      ...GameEvents.starShower.looms,
    ]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: GameIcon(def.icon, size: 40)),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      expect(key('icon-fallback'), findsNothing, reason: def.icon);
    }
  });
}
