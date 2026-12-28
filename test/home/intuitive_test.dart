// 1.8: a new player sees what everyone does, and nothing before its time.
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/calm.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/crew.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dreamloom/core/clock.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

GameState _fresh([int step = 0]) =>
    GameState.initial(appStart.millisecondsSinceEpoch)
        .copyWith(tutorialStep: step);

void main() {
  group('Calm: nothing before its time', () {
    test('the dock is empty for Luma, then whole: the Shop too (1.9.1)', () {
      expect(Calm.dock(_fresh()), isEmpty);
      final done = _fresh(GameState.tutorialDone);
      expect(Calm.dock(done), [0, 3, 1, 2, 4]);
      expect(Calm.numbers(done), isTrue);
      expect(Calm.news(done), isFalse);
      final grown = done.copyWith(
        growth: GrowthState(town: Calm.settledAt.toDouble()),
      );
      expect(Calm.dock(grown), [0, 3, 1, 2, 4]);
      expect(Calm.news(grown), isTrue);
    });

    testWidgets('a first look: the town, one number and Settings', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester);
      await h.skipIntro(tester);
      for (final k in ['nav', 'journal', 'info-stars', 'goal-card', 'income']) {
        expect(find.byKey(Key(k)), findsNothing, reason: k);
      }
      expect(find.byKey(const Key('dreamlight')), findsOneWidget);
    });

    testWidgets('a player from an older version keeps every place', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame().copyWith(dawnCount: 2));
      await h.pump(tester);
      for (final t in ['Town', 'Upgrades', 'Helpers', 'Build', 'Shop']) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      expect(find.byKey(const Key('journal')), findsOneWidget);
      expect(find.byKey(const Key('goal-card')), findsOneWidget);
    });
  });

  testWidgets('the first four looms, the well and the Post share the opening '
      'view on a small phone', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester, width: 360, height: 640);
    final cam = h.world.widget.home.camera;
    final all = [TownMap.well, TownMap.post, ...TownMap.loomPlots.take(4)];
    for (final p in all) {
      final at = cam.toScreen(p);
      expect(at.dx, inInclusiveRange(30, 330), reason: '$p');
      expect(at.dy, inInclusiveRange(110, 640 - 100), reason: '$p');
    }
  });

  group('the crew', () {
    Future<AppHarness> busy(WidgetTester tester) async {
      final h = AppHarness(save: playedFor(const Duration(minutes: 90)));
      await h.pump(tester);
      return h;
    }

    /// Everything [id] picks up, and where they leave it, in 90 seconds.
    Set<(String, String?)> work(AppHarness h, String id) {
      final m = h.world.town.scene.crew.firstWhere((c) => c.id == id);
      final seen = <(String, String?)>{};
      for (var i = 0; i < 900; i++) {
        final drop = m.update(0.1);
        if (drop != null) seen.add((drop.$2, drop.$1.into));
      }
      return seen;
    }

    testWidgets('everyone carries their goods to the next place', (
      tester,
    ) async {
      final h = await busy(tester);
      expect(h.game.well.keeper && h.game.post.keeper, isTrue);
      expect(work(h, 'keeper_well'), contains((Goods.moon, 'loom_0')));
      expect(work(h, 'keeper_post'), contains((Goods.dream, 'post')));
      final loom = h.game.looms.indexWhere((l) => l.hasHelper);
      expect(work(h, 'helper_$loom'), {(Goods.dream, 'post')});
    });

    testWidgets('a carrier brings letters home, and is paid in light', (
      tester,
    ) async {
      final h = await busy(tester);
      final m = h.world.town.scene.crew.firstWhere((c) => c.id == 'carrier_0');
      expect(m.stops.first.take, Goods.letter);
      expect(m.stops.last.into, 'home_0');
      expect(m.stops.last.pays, Goods.light);
    });

    test('without work they finish the round and wait at the start', () {
      final m = CrewMember(
        id: 'x',
        walk: const ['a', 'b'],
        idle: 'a',
        stops: const [
          CrewStop(TownMap.well, take: Goods.moon),
          CrewStop(TownMap.lantern, into: 'lantern'),
        ],
      );
      m.update(0.1);
      for (var i = 0; i < 10; i++) {
        m.update(0.1);
      }
      expect(m.moving, isTrue);
      m.active = false;
      for (var i = 0; i < 600; i++) {
        m.update(0.1);
      }
      expect(m.moving, isFalse);
      expect(m.stop, 0);
      expect(m.carries, isNull);
      expect(m.hop, 0);
    });
  });

  testWidgets('a fuller porch is a bigger pile', (tester) async {
    int pile(AppHarness h) => h.world.town.scene.sprites
        .where((s) => s.id.startsWith('store_dream_'))
        .length;
    final g = playedFor(const Duration(minutes: 90));
    final h = AppHarness(save: g);
    await h.pump(tester);
    final cap = Pipeline.porchCap(h.game);
    h.c.debugSetGame(h.game.copyWith(porch: 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(pile(h), lessThan(2));
    h.c.debugSetGame(h.game.copyWith(porch: cap));
    await tester.pump(const Duration(milliseconds: 200));
    expect(pile(h), 6);
  });

  testWidgets('the first card: goods in, goods out, Upgrade', (tester) async {
    final h = AppHarness(
      save: _fresh(3).copyWith(
        dreamlight: 5000,
        hintsSeen: {'intro'},
        unlocked: {'well', 'loom', 'post', 'loom_helper'},
      ),
      asIs: true,
    );
    await h.pump(tester);
    h.world.openCard('loom_0');
    await h.settle(tester);
    expect(find.byKey(const Key('card-goods')), findsOneWidget);
    expect(find.byKey(const Key('card-up-x10')), findsNothing);
    expect(find.byKey(const Key('card-rate')), findsNothing);
    await tester.tap(find.byKey(const Key('card-up-x1')));
    await tester.pump();
    expect(h.game.looms[0].level, greaterThan(1));
    expect(h.game.station(StationId.well).level, 1);
  });

  test('the first draw fills the empty bucket; later ones add to it', () {
    var g = _fresh();
    expect(g.well.stock, 0);
    GameState draw(GameState s) {
      var t = appStart;
      var n = Engine.tapWell(s, t);
      for (var i = 0; i < 100; i++) {
        t = t.add(const Duration(milliseconds: 100));
        n = Engine.tick(n, 0.1, t, FixedRandomSource(0.5));
      }
      return n;
    }

    g = draw(g);
    expect(g.well.stock, Pipeline.wellCap(g));
    final low = draw(g.withStation(StationId.well, g.well.copyWith(stock: 0)));
    expect(low.well.stock, greaterThan(0));
    expect(low.well.stock, lessThan(Pipeline.wellCap(g)));
    // Whoever skips the tutorial has the full bucket at once.
    final skipped = Engine.skipTutorial(_fresh(), appStart);
    expect(skipped.well.stock, Pipeline.wellCap(skipped));
  });
}
