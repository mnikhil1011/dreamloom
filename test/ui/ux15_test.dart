// The 1.5 UX rules: a calm map, one close rule, and buttons that say
// what they need.
import 'dart:async';
import 'dart:math' as math;

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/breakdown.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:dreamloom/ui/widgets/murmur_ticker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

Finder key(String k) => find.byKey(Key(k));

double contrast(Color a, Color b) {
  final l1 = a.computeLuminance(), l2 = b.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  GameState twelveMinutes() =>
      Engine.claimChest(playedFor(const Duration(minutes: 12)), appStart);

  group('U1: a clear map', () {
    testWidgets('with the card closed at least 70% of the screen is town', (
      tester,
    ) async {
      // 1080x2400 at 3x.
      final h = AppHarness(save: twelveMinutes());
      await h.pump(tester, width: 360, height: 800);
      await tester.pump(MurmurTicker.showFor);
      await h.settle(tester);
      expect(key('murmur'), findsNothing);
      double area(Finder f) => f.evaluate().isEmpty
          ? 0
          : tester.getSize(f.first).width * tester.getSize(f.first).height;
      final covered =
          // The top bar with its flow strip, across the whole width.
          360 * (tester.getRect(key('flow-strip')).bottom) +
          area(key('nav')) +
          area(key('next-unlock')) +
          area(key('goals-button')) +
          area(key('open-minigames'));
      expect(1 - covered / (360 * 800), greaterThanOrEqualTo(0.7));
      // One goal chip at most.
      expect(key('chip-close').evaluate().length, lessThanOrEqualTo(1));
    });

    testWidgets('town news shows for six seconds, then waits in the goals, '
        'also after a restart', (tester) async {
      var h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(key('murmur'), findsOneWidget);
      await tester.pump(MurmurTicker.showFor);
      await h.settle(tester);
      expect(key('murmur'), findsNothing);
      await h.tap(tester, 'goals-button');
      expect(key('goals-news'), findsOneWidget);

      final saved = h.game;
      await tester.pumpWidget(const SizedBox());
      h = AppHarness(save: saved, asIs: true);
      await h.pump(tester);
      expect(key('murmur'), findsNothing);
    });

    testWidgets('an upgrade arrow shows only when you can pay', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final well = h.world.town.scene.byId('well')!;
      expect(well.fx!.badge, isFalse);
      h.c.debugSetGame(h.game.copyWith(dreamlight: 1e6));
      await h.settle(tester);
      expect(h.world.town.scene.byId('well')!.fx!.badge, isTrue);
    });
  });

  group('U2: one close rule', () {
    /// Opens something, then closes it three ways.
    Future<void> closes(
      WidgetTester tester,
      AppHarness h,
      Future<void> Function() open,
      Finder shown,
      Finder x,
    ) async {
      for (final how in ['x', 'outside', 'swipe']) {
        await open();
        await h.settle(tester, frames: 16);
        expect(shown, findsOneWidget, reason: how);
        expect(tester.getSize(x.last).shortestSide, greaterThanOrEqualTo(48));
        switch (how) {
          case 'x':
            await tester.tap(x.last);
          case 'outside':
            await tester.tapAt(const Offset(200, 6));
          default:
            await tester.fling(shown, const Offset(0, 500), 1500);
        }
        await h.settle(tester, frames: 16);
        expect(shown, findsNothing, reason: how);
      }
    }

    testWidgets('a sheet that is one long list', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await closes(
        tester,
        h,
        () => tester.tap(key('flow-strip')),
        find.byType(FlowExplainer),
        find.byTooltip('Close'),
      );
    });

    testWidgets('the settings sheet', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await closes(
        tester,
        h,
        () => tester.tap(find.byTooltip('Settings')),
        key('set-sound'),
        find.byTooltip('Close'),
      );
    });

    testWidgets('a pop-up (the daily chest), which then stays closed', (
      tester,
    ) async {
      for (final how in ['x', 'outside', 'swipe']) {
        final h = AppHarness(
          save: quietGame(now: appStart.subtract(const Duration(days: 1)))
              .copyWith(lastSeenMs: appStart.millisecondsSinceEpoch),
        );
        await h.pump(tester);
        expect(key('chest'), findsOneWidget);
        switch (how) {
          case 'x':
            await tester.tap(key('dialog-close'));
          case 'outside':
            await tester.tapAt(const Offset(200, 6));
          default:
            await tester.fling(
              find.text('Daily dream chest'),
              const Offset(0, 300),
              1200,
            );
        }
        await h.settle(tester, frames: 16);
        expect(key('chest'), findsNothing, reason: how);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a tap on empty ground closes the station card', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      h.world.openCard('well');
      await h.settle(tester);
      expect(key('station-panel'), findsOneWidget);
      // A spot with no building near it.
      final cam = h.world.widget.home.camera;
      final box = tester.getRect(find.byType(LayoutBuilder).first);
      Offset? free;
      for (var y = 190.0; y < 400 && free == null; y += 14) {
        for (var x = 20.0; x < box.width - 20; x += 14) {
          final p = Offset(x, y);
          final near = h.world.town.scene.sprites.any(
            (s) => s.tappable && (cam.toScreen(s.pos) - p).distance < 110,
          );
          if (!near) free = p;
        }
      }
      await tester.tapAt(free!);
      await h.settle(tester);
      expect(key('station-panel'), findsNothing);
    });
  });

  group('U3: buttons say what they need', () {
    testWidgets('a price out of reach names the gap in readable text', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame(dreamlight: 0));
      await h.pump(tester);
      h.world.openCard('well');
      await h.settle(tester);
      final b = tester.widget<BuyButton>(key('card-up-x1'));
      expect(b.state, BuyState.short);
      expect(b.line, startsWith('Need '));
      expect(b.line, endsWith(' more'));
      expect(find.text(b.line), findsWidgets);
    });

    testWidgets('Max names the level it reaches', (tester) async {
      final h = AppHarness(save: quietGame(dreamlight: 1e5));
      await h.pump(tester);
      h.world.openCard('well');
      await h.settle(tester);
      final before = h.game.well.level;
      final label = tester.widget<BuyButton>(key('card-up-max')).label;
      final to = int.parse(RegExp(r'Lv (\d+)').firstMatch(label)!.group(1)!);
      expect(to, greaterThan(before));
      await h.tap(tester, 'card-up-max');
      expect(h.game.well.level, to);
    });

    test('every state has its own look and text', () {
      BuyButton b({double? cost = 10, double have = 0, String? locked}) =>
          BuyButton(
            label: 'Hire',
            cost: cost,
            have: have,
            format: (v) => v.toStringAsFixed(0),
            lockedText: locked,
            onBuy: () {},
          );
      expect(b(have: 10).state, BuyState.ready);
      expect(b(have: 4).line, 'Need 6 more');
      expect(b(locked: 'Not yet', have: 99).state, BuyState.locked);
      expect(b(cost: null).line, 'Max');
    });

    test('button text has at least 4.5:1 contrast', () {
      for (final (name, back, ink) in [
        ('gold', Palette.moonGold, Palette.skyTop),
        for (final (i, c) in Palette.aurora.indexed)
          ('aurora $i', c, Palette.skyTop),
        ('danger', Palette.danger, Palette.skyTop),
        ('off', Palette.cardHigh, Palette.text),
      ]) {
        expect(contrast(back, ink), greaterThanOrEqualTo(4.5), reason: name);
        // Pressed, bright buttons darken: still readable.
        if (ink == Palette.skyTop && name != 'aurora 1') {
          expect(
            contrast(Color.lerp(back, Colors.black, 0.22)!, ink),
            greaterThanOrEqualTo(3),
            reason: '$name pressed',
          );
        }
      }
    });
  });

  group('U4 and U5: one name, and the way back to the map', () {
    testWidgets('a loom has one name on the card, the lists and the map', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      const name = 'Flying Dreams Loom';
      expect(stationName(h.game, const StationRef.loom(0)), name);
      expect(h.world.town.scene.byId('loom_0')!.semanticLabel, contains(name));
      await h.openTab(tester, 'Upgrades');
      expect(find.textContaining(name), findsWidgets);
      await h.openTab(tester, 'Keepers');
      await h.scrollTo(tester, key('helper-0'));
      expect(find.textContaining(name), findsWidgets);
    });

    testWidgets('"Show on map" goes to the building', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await h.openTab(tester, 'Upgrades');
      expect(key('tab-header'), findsOneWidget);
      await h.tap(tester, 'show-post');
      await h.settle(tester, frames: 20);
      expect(h.container.read(gameProvider).tab, 0);
      final at = h.world.screenOf(StationId.post.name)!;
      final size = tester.getSize(find.byType(Stack).first);
      expect((at - size.center(Offset.zero)).distance, lessThan(200));
    });

    testWidgets('a loom card links to its boost', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      h.world.openCard('loom_0');
      await h.settle(tester);
      await h.tap(tester, 'card-boosts');
      expect(h.container.read(gameProvider).tab, 1);
      expect(key('up-0'), findsOneWidget);
      expect(key('boost-focus-clear'), findsOneWidget);
    });
  });

  group('U4: every number says where it comes from', () {
    test('the factors multiply up to the number shown', () {
      for (final minutes in [3, 12, 40]) {
        final g = playedFor(Duration(minutes: minutes)).copyWith(
          moonstones: 7,
          boostEndMs: appStart.millisecondsSinceEpoch + 60000,
        );
        for (final r in [
          const StationRef(StationId.well),
          const StationRef(StationId.post),
          const StationRef.loom(0),
        ]) {
          final b = Breakdown.station(g, r, appStart)!;
          expect(
            b.product,
            closeTo(b.total, b.total * 1e-6),
            reason: '${b.title} after $minutes min',
          );
        }
        final all = Breakdown.income(g, appStart, byHand: true);
        expect(all.product, closeTo(all.total, all.total * 1e-6));
      }
    });

    testWidgets('a stat opens its breakdown; a held price its currency', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      h.world.openCard('well');
      await h.settle(tester);
      await h.tap(tester, 'card-stat');
      expect(key('breakdown'), findsOneWidget);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
      await tester.longPress(key('card-up-x1'));
      await h.settle(tester);
      expect(key('resource-dreamlight'), findsOneWidget);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
      await tester.longPress(key('info-dreamlight'));
      await h.settle(tester);
      expect(key('breakdown'), findsOneWidget);
    });
  });

  testWidgets('U6: goals and Center sit in the lower right', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    final goals = tester.getCenter(key('goals-button'));
    expect(goals.dy, greaterThan(860 * 0.6));
    expect(goals.dx, greaterThan(411 * 0.6));
    expect(key('center-map'), findsNothing);
    h.world.widget.home.camera.panBy(const Offset(-900, -700));
    await tester.pump();
    expect(tester.getCenter(key('center-map')).dy, greaterThan(860 * 0.6));
    await tester.tap(key('center-map'));
    await h.settle(tester, frames: 25);
    expect(key('center-map'), findsNothing);
  });

  testWidgets('a building is tagged New until its card is opened', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.openTab(tester, 'Upgrades');
    final row = key('station-row-loom_0');
    final tag = find.descendant(of: row, matching: find.byType(NewTag));
    expect(tag, findsOneWidget);
    await h.tap(tester, 'station-row-loom_0');
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester);
    expect(tag, findsNothing);
    expect(h.game.hintsSeen, contains(NewTag.hint('loom_0')));
  });

  testWidgets('messages wait their turn', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    // Two in a row: the first is still up, the second follows.
    unawaited(h.c.restorePurchases());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(Messages.nothingToRestore), findsOneWidget);
    unawaited(h.c.restorePurchases());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await h.settle(tester);
    expect(find.text(Messages.nothingToRestore), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await h.settle(tester);
    expect(find.byType(SnackBar), findsNothing);
  });
}
