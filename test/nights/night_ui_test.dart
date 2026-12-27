import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/nights.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/ads_service.dart';
import 'package:dreamloom/ui/nights/night_layer.dart';
import 'package:dreamloom/ui/nights/night_look.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';
import '../world/world_test_utils.dart'
    show capture, captureScreens, loadFonts, testBank;

/// Special nights on the screen: the look, the lights, the treats.
/// CAPTURE_SCREENSHOTS=1 writes docs/screens19/night_*.png.
void main() {
  final full = DateTime(2027, 6, 18, 20);
  final quiet = DateTime(2027, 6, 11, 20);
  final diwali = DateTime(2027, 10, 29, 20);

  setUpAll(loadFonts);
  tearDown(Nights.reset);

  GameState player(DateTime now) => quietGame(now: now).copyWith(
    installMs: now.subtract(const Duration(days: 9)).millisecondsSinceEpoch,
    lastSeenMs: now.millisecondsSinceEpoch,
    stats: quietGame(now: now).stats.copyWith(playSeconds: 3600),
  );

  Future<AppHarness> start(
    WidgetTester tester,
    DateTime now, {
    GameState? save,
    AdOutcome ad = AdOutcome.earned,
    double width = 411,
    double height = 860,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    final h = AppHarness(save: save ?? player(now), adOutcome: ad);
    h.clock.set(now);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: reduceMotion,
    );
    return h;
  }

  Finder key(String k) => find.byKey(Key(k));

  testWidgets('a quiet evening has none of it', (tester) async {
    await start(tester, quiet);
    expect(find.byType(NightLayer), findsOneWidget);
    expect(key('night-air'), findsNothing);
    expect(key('night-button'), findsNothing);
  });

  testWidgets('the first treat, a light, the next light', (tester) async {
    final h = await start(tester, full);
    await h.play(tester, const Duration(milliseconds: 300));
    expect(key('night-air'), findsOneWidget);
    expect(find.text('Open!'), findsOneWidget);
    await h.tap(tester, 'night-button');
    await h.settle(tester);
    expect(find.text('Full Moon Night'), findsWidgets);
    await h.tap(tester, 'night-take');
    expect(h.game.nights.taken, 1);
    expect(find.text('Catch 3 more moonbeams over the town'), findsOneWidget);
    expect(find.text('+2 moon shards'), findsOneWidget);
    Navigator.of(tester.element(key('night-sheet'))).pop();
    await h.settle(tester);
    expect(find.text('0/3'), findsOneWidget);

    await h.play(tester, const Duration(seconds: 4));
    await h.settle(tester);
    expect(key('night-light-0'), findsOneWidget);
    await tester.tap(key('night-light-0'));
    await h.settle(tester);
    expect(h.game.nights.caught, 1);
    expect(find.text('1/3'), findsOneWidget);
    expect(key('night-light-1'), findsNothing);
    await h.play(tester, const Duration(seconds: 21));
    await h.settle(tester);
    expect(key('night-light-1'), findsOneWidget);
  });

  testWidgets('a shower for an ad: the sheet makes room, lights are there', (
    tester,
  ) async {
    final h = await start(tester, diwali);
    await h.play(tester, const Duration(milliseconds: 300));
    await h.tap(tester, 'night-button');
    await h.settle(tester);
    // First the present: the ad waits until there is nothing to open.
    expect(key('night-shower'), findsNothing);
    await h.tap(tester, 'night-take');
    expect(Engine.isBoosted(h.game, h.clock.now()), isTrue);
    await h.tap(tester, 'night-shower');
    await h.settle(tester, frames: 20);
    expect(h.ads.shown, [AdPlacement.nightShower]);
    expect(key('night-sheet'), findsNothing);
    for (var i = 0; i < 10; i++) {
      await tester.tap(key('night-light-$i'));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await h.settle(tester);
    expect(h.game.nights.caught, 10);
    expect(find.text('Open!'), findsOneWidget);
    // Let the pop-ups go.
    await h.settle(tester, frames: 30);
  });

  testWidgets('an ad closed early gives nothing and takes nothing', (
    tester,
  ) async {
    final h = await start(tester, diwali, ad: AdOutcome.dismissed);
    await h.play(tester, const Duration(milliseconds: 300));
    h.c.takeNightTreat();
    expect(await h.c.nightShower(), isFalse);
    expect(h.game.nights.shower, 0);
    expect(NightRules.canShower(h.game, h.clock.now()), isTrue);
  });

  testWidgets('all treats taken: once more for an ad, then a keepsake', (
    tester,
  ) async {
    final base = NightRules.tick(player(full), full);
    final h = await start(
      tester,
      full,
      save: base.copyWith(nights: base.nights.copyWith(caught: 40, taken: 5)),
    );
    await h.play(tester, const Duration(milliseconds: 300));
    await h.tap(tester, 'night-button');
    await h.settle(tester);
    final before = h.game.stars;
    await h.tap(tester, 'night-take');
    expect(h.game.stars, before + 10);
    expect(key('night-done'), findsOneWidget);
    await h.tap(tester, 'night-twice');
    await h.settle(tester);
    expect(h.game.stars, before + 20);
    expect(key('night-twice'), findsNothing);
    await h.scrollTo(tester, find.text('Your keepsakes'));
    expect(find.text('Your keepsakes'), findsOneWidget);
  });

  testWidgets('on a quiet day the Journal shows the real moon and what comes', (
    tester,
  ) async {
    final h = await start(tester, quiet);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'journal-sky');
    await h.settle(tester, frames: 16);
    expect(
      find.descendant(
        of: key('night-sheet'),
        matching: find.text('First quarter'),
      ),
      findsOneWidget,
    );
    expect(find.text('Full Moon Night'), findsWidgets);
    expect(find.text('In 7 days'), findsOneWidget);
    expect(key('night-take'), findsNothing);
  });

  testWidgets('with animations off it holds still and still works', (
    tester,
  ) async {
    final h = await start(tester, full, reduceMotion: true);
    await h.play(tester, const Duration(seconds: 5));
    await h.settle(tester);
    final a = tester.getCenter(key('night-light-0'));
    await h.settle(tester, frames: 20);
    expect(tester.getCenter(key('night-light-0')), a);
    await tester.tap(key('night-light-0'));
    await h.settle(tester, frames: 20);
    expect(h.game.nights.caught, 1);
  });

  testWidgets('fits small phones, big text and a tablet', (tester) async {
    for (final (w, h0, scale) in [
      (320.0, 568.0, 1.0),
      (320.0, 640.0, 2.0),
      (360.0, 740.0, 1.6),
      (800.0, 1280.0, 1.3),
    ]) {
      await tester.pumpWidget(const SizedBox());
      final now = DateTime(2027, 4, 7, 20); // The longest name.
      final h = await start(
        tester,
        now,
        width: w,
        height: h0,
        textScale: scale,
      );
      await h.play(tester, const Duration(seconds: 5));
      await h.settle(tester);
      expect(tester.takeException(), isNull, reason: '$w x $h0 @$scale');
      // On the screen and free to be tapped once the passing pop-ups go.
      for (
        var i = 0;
        i < 30 && key('night-light-0').hitTestable().evaluate().isEmpty;
        i++
      ) {
        await h.play(tester, const Duration(seconds: 2));
        await h.settle(tester, frames: 10);
      }
      await tester.tap(key('night-light-0'));
      await h.settle(tester, frames: 20);
      expect(h.game.nights.caught, 1, reason: '$w x $h0 @$scale');
      await h.tap(tester, 'night-button');
      await h.settle(tester);
      expect(key('night-sheet'), findsOneWidget);
      await h.scrollTo(tester, find.text('Coming up'));
      expect(tester.takeException(), isNull, reason: '$w x $h0 @$scale');
    }
  });

  testWidgets('every look can be drawn, and every phase of the moon', (
    tester,
  ) async {
    final time = ValueNotifier(7.3);
    addTearDown(time.dispose);
    for (final look in NightLook.values) {
      await tester.pumpWidget(
        CustomPaint(
          size: const Size(400, 800),
          painter: NightAir(look: look, time: time, garlandTop: 100),
        ),
      );
      time.value += 40;
      await tester.pump();
    }
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: [for (var i = 0; i <= 20; i++) MoonDisc(phase: i / 20)],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  if (captureScreens) {
    for (final (name, now) in [
      ('full_moon', full),
      ('new_moon', DateTime(2027, 6, 4, 20)),
      ('holi', DateTime(2027, 3, 23, 20)),
      ('diwali', diwali),
      ('eid', DateTime(2027, 3, 10, 20)),
      ('lunar_new_year', DateTime(2027, 2, 7, 20)),
      ('winter', DateTime(2027, 12, 25, 20)),
      ('hearts', DateTime(2027, 2, 13, 20)),
      ('ugadi', DateTime(2027, 4, 7, 20)),
      ('new_year', DateTime(2027, 12, 31, 20)),
      ('sleep_day', DateTime(2027, 3, 13, 20)),
      ('stars', DateTime(2027, 8, 12, 20)),
    ]) {
      testWidgets('picture: $name', (tester) async {
        final g = playedFor(const Duration(minutes: 70), end: now).copyWith(
          installMs: now
              .subtract(const Duration(days: 9))
              .millisecondsSinceEpoch,
        );
        final bank = testBank();
        await preloadTown(tester, bank, g);
        final h = AppHarness(save: g, sprites: () => bank);
        h.clock.set(now);
        await h.pump(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await h.play(tester, const Duration(seconds: 5));
        await h.settle(tester, frames: 30);
        await capture(
          tester,
          const Key('screen'),
          'night_$name',
          dir: 'docs/screens19',
          pixelRatio: 1.5,
        );
        if (name == 'full_moon' || name == 'diwali') {
          h.c.takeNightTreat();
          await h.tap(tester, 'night-button');
          await h.settle(tester, frames: 20);
          await capture(
            tester,
            const Key('screen'),
            'night_${name}_sheet',
            dir: 'docs/screens19',
            pixelRatio: 1.5,
          );
        }
      });
    }
  }
}
