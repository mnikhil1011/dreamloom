import 'dart:async';
import 'dart:typed_data';

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart';

void main() {
  testWidgets('the town says it is loading until its pictures are here', (
    tester,
  ) async {
    final gate = Completer<void>();
    final bank = SpriteBank(
      manifest: loadManifest(),
      loader: (asset) async {
        await gate.future;
        return Uint8List(0); // nothing can be decoded: it still ends
      },
    );
    addTearDown(bank.dispose);
    const names = ['moon_well', 'luma_idle_3'];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TownLoading(bank: bank, names: () => names),
        ),
      ),
    );
    unawaited(bank.ensure(names));
    await tester.pump();
    expect(find.byKey(const Key('town-loading')), findsOneWidget);
    expect(tester.widget<SoftBar>(find.byType(SoftBar)).value, 0);
    gate.complete();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.byKey(const Key('town-loading')), findsNothing);
  });

  group('Luma points at the well, not at the loading card', () {
    GameState first() =>
        GameState.initial(appStart.millisecondsSinceEpoch)
            .copyWith(hintsSeen: {GameController.introHint});
    LumaGuideState guide(WidgetTester tester) =>
        tester.state<LumaGuideState>(find.byType(LumaGuide));

    testWidgets('she starts once the pictures are here', (tester) async {
      final gate = Completer<void>();
      final h = AppHarness(
        save: first(),
        asIs: true,
        sprites: () => SpriteBank(
          manifest: loadManifest(),
          loader: (asset) async {
            await gate.future;
            return Uint8List(0); // cannot be decoded: it still counts as in
          },
        ),
      );
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 2));
      expect(h.game.tutorialStep, 0);
      expect(find.byKey(const Key('town-loading')), findsOneWidget);
      expect(guide(tester).playing, isEmpty);
      gate.complete();
      for (var i = 0; i < 40 && guide(tester).playing.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await h.play(tester, const Duration(milliseconds: 500));
      }
      expect(find.byKey(const Key('town-loading')), findsNothing);
      expect(guide(tester).playing, 'tut-0');
    });

    testWidgets('pictures that hang do not stop her', (tester) async {
      final h = AppHarness(save: first(), asIs: true, sprites: slowSpriteBank);
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 5));
      expect(guide(tester).playing, isEmpty);
      await h.play(tester, WorldHomeState.arriveLimit);
      expect(guide(tester).playing, 'tut-0');
      await tester.pump();
      expect(
        find.byKey(const Key('town-loading')),
        findsNothing,
        reason: 'she never speaks over the card',
      );
    });

    // QA (2.0): on a slow phone the pictures take a minute or more.
    testWidgets('pictures that come slowly: she waits for them all', (
      tester,
    ) async {
      final waiting = <Completer<void>>[];
      final h = AppHarness(
        save: first(),
        asIs: true,
        sprites: () => SpriteBank(
          manifest: loadManifest(),
          loader: (asset) async {
            final gate = Completer<void>();
            waiting.add(gate);
            await gate.future;
            return Uint8List(0);
          },
        ),
      );
      await h.pump(tester);
      final card = find.byKey(const Key('town-loading'));
      var waited = 0;
      for (var i = 0; i < 60 && card.evaluate().isNotEmpty; i++) {
        expect(guide(tester).playing, isEmpty, reason: 'after $waited s');
        if (waiting.isNotEmpty) waiting.removeAt(0).complete();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await h.play(tester, const Duration(seconds: 10));
        waited += 10;
      }
      expect(waited, greaterThan(30));
      expect(card, findsNothing);
      await h.play(tester, const Duration(seconds: 1));
      expect(guide(tester).playing, 'tut-0');
    });
  });

  // QA, 2.0: a call while a slow phone loads the town, and the loading card
  // was gone with Luma pointing at an empty meadow.
  group('time that is no waiting does not make Luma give up', () {
    GameState first() =>
        GameState.initial(appStart.millisecondsSinceEpoch)
            .copyWith(hintsSeen: {GameController.introHint});
    LumaGuideState guide(WidgetTester tester) =>
        tester.state<LumaGuideState>(find.byType(LumaGuide));
    SpriteBank slow() => SpriteBank(
      manifest: loadManifest(),
      loader: (asset) => Completer<Uint8List>().future,
    );

    testWidgets('a minute in another app while the town loads', (tester) async {
      final h = AppHarness(save: first(), asIs: true, sprites: slow);
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 3));
      final card = find.byKey(const Key('town-loading'));
      expect(card, findsOneWidget);
      void go(List<AppLifecycleState> states) =>
          states.forEach(tester.binding.handleAppLifecycleStateChanged);
      go([
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      h.clock.advance(const Duration(minutes: 1));
      go([
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await h.play(tester, const Duration(seconds: 3));
      expect(card, findsOneWidget);
      expect(guide(tester).playing, isEmpty);
      // A picture that hangs still doesn't keep her for good.
      await h.play(tester, const Duration(seconds: 21));
      await h.play(tester, const Duration(seconds: 1));
      expect(card, findsNothing);
      expect(guide(tester).playing, 'tut-0');
    });
  });

  testWidgets('no "+1/s" before anything earns by itself', (tester) async {
    final h = AppHarness(save: freshGame());
    await h.pump(tester);
    expect(find.byKey(const Key('income')), findsNothing);
  });

  testWidgets('back in a big town, her lesson waits for the pictures', (
    tester,
  ) async {
    final quiet = quietGame(dreamlight: 0);
    final gate = Completer<void>();
    final h = AppHarness(
      save: quiet.copyWith(
        seenLessons: {for (final l in Lessons.all) l.id}..remove('works'),
        unlocked: {...quiet.unlocked, 'works'},
      ),
      asIs: true,
      sprites: () => SpriteBank(
        manifest: loadManifest(),
        loader: (asset) async {
          await gate.future;
          return Uint8List(0); // cannot be decoded: it still counts as in
        },
      ),
    );
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    await h.play(tester, const Duration(seconds: 3));
    expect(find.byKey(const Key('town-loading')), findsOneWidget);
    expect(guide.playing, isEmpty);
    gate.complete();
    for (var i = 0; i < 40 && guide.playing.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await h.play(tester, const Duration(milliseconds: 500));
    }
    expect(guide.playing, 'lesson-works');
  });
}
