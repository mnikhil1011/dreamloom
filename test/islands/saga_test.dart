// The season's story (1.9): its order, its scenes on the screen, and in
// pictures (docs/screens15/ with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/saga.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/saga.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/trade_state.dart';
import 'package:dreamloom/ui/islands/island_status.dart';
import 'package:dreamloom/ui/islands/saga_scene.dart';
import 'package:dreamloom/ui/islands/world_map.dart';
import 'package:dreamloom/ui/screens/diary_sheet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'sea_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));

  GameState game({
    int heard = 0,
    double town = 30,
    Set<IslandId> visited = const {
      IslandId.sleepsea,
      IslandId.stargarden,
      IslandId.dunes,
    },
    int level = 0,
    bool keepers = true,
  }) {
    final s = atSea(seaMid);
    return s
        .copyWith(
          growth: s.growth.copyWith(town: town),
          islands: s.islands.copyWith(
            visited: visited,
            saga: heard,
            trade: TradeState(levels: [level, level, level, level]),
          ),
        )
        .withStation(StationId.well, s.well.copyWith(keeper: keepers))
        .withStation(StationId.post, s.post.copyWith(keeper: keepers));
  }

  group('its order', () {
    test('a scene waits for the town, the island or the landmark', () {
      expect(SagaRules.waiting(game(town: 4)), isNull);
      expect(SagaRules.waiting(game(town: 5))?.id, 'loose_thread');
      expect(SagaRules.waiting(game(keepers: false)), isNull);
      expect(SagaRules.waiting(game(heard: 3, visited: const {})), isNull);
      expect(SagaRules.waiting(game(heard: 3))?.id, 'the_great_loom');
      expect(SagaRules.waiting(game(heard: 4, level: 4)), isNull);
      expect(SagaRules.waiting(game(heard: 4, level: 5))?.id, 'bell_ringer');
      expect(
        SagaRules.waiting(game().copyWith(tutorialStep: 0)),
        isNull,
        reason: 'not during the first lessons',
      );
    });

    test('it is told to its end, once, and pays', () {
      var s = game(level: 30);
      final stars = s.stars;
      for (final scene in Saga.scenes) {
        expect(SagaRules.waiting(s), scene);
        expect(SagaRules.tells(s, scene.teller), isTrue);
        s = SagaRules.hear(s);
      }
      expect(SagaRules.over(s), isTrue);
      expect(SagaRules.hear(s), same(s));
      expect(
        s.stars - stars,
        (Saga.scenes.length - 1) * Saga.gems + Saga.lastGems,
      );
      expect(IslandsState.fromJson(s.islands.toJson()).saga, s.islands.saga);
      expect(IslandsState.fromJson(const {'saga': 'x'}).saga, 0);
    });

    test('scenes are short, and the chapters come in order', () {
      var chapter = 1;
      for (final s in Saga.scenes) {
        expect(s.chapter, inInclusiveRange(chapter, chapter + 1));
        chapter = s.chapter;
        expect(s.lines.length, inInclusiveRange(2, 4), reason: s.id);
        for (final (_, text) in s.lines) {
          expect(text.length, lessThanOrEqualTo(72), reason: text);
        }
      }
      expect(chapter, Saga.chapters.length);
      expect({for (final s in Saga.scenes) s.id}.length, Saga.scenes.length);
    });

    test('the map says who has a story', () {
      final s = game(heard: 3);
      final sea = PlaceStatus.of(s, IslandId.sleepsea, appStart);
      expect(sea.line, 'Mossback has a story for you');
      expect(
        sea.ready,
        PlaceStatus.of(game(heard: 4), IslandId.sleepsea, appStart).ready + 1,
      );
    });
  });

  Future<AppHarness> open(
    WidgetTester tester,
    GameState s, {
    double width = 360,
    double height = 760,
    double textScale = 1,
    bool still = false,
  }) async {
    final h = AppHarness(save: s, asIs: true);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: still,
    );
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  testWidgets('tap by tap from the bubble, and paid once', (tester) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, game(heard: 3));
    // The keeper's line lies over the scene for a while.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, 'saga_bubble');
    await h.tap(tester, 'story-mossback');
    await h.settle(tester, frames: 20);
    final stars = h.game.stars;
    for (var i = 0; i < Saga.scenes[3].lines.length; i++) {
      expect(find.text(Saga.scenes[3].lines[i].$2), findsOneWidget);
      await shot(tester, 'saga_3_$i');
      await tester.tap(key('saga-line'));
      await h.settle(tester, frames: 10);
    }
    await tester.pump(const Duration(seconds: 2));
    await h.settle(tester, frames: 20);
    expect(key('saga'), findsNothing);
    expect(h.game.islands.saga, 4);
    expect(h.game.stars, stars + Saga.gems);
    expect(key('folk-mossback'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip ends it, and so does Back', (tester) async {
    final h = await open(tester, game(heard: 3, level: 9));
    for (final (i, back) in [false, true].indexed) {
      expect(h.game.islands.saga, 3 + i);
      SagaPage.open(
        tester.element(find.byType(Scaffold).first),
        SagaRules.waiting(h.game)!,
      ).ignore();
      await h.settle(tester, frames: 20);
      if (back) {
        await tester.binding.handlePopRoute();
      } else {
        await h.tap(tester, 'saga-skip');
      }
      await tester.pump(const Duration(seconds: 2));
      await h.settle(tester, frames: 20);
      expect(key('saga'), findsNothing);
      expect(h.game.islands.saga, 4 + i);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('at the Great Loom it waits on the map', (tester) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, game(heard: 11, level: 6));
    WorldMapPage.open(tester.element(find.byType(Scaffold).first)).ignore();
    await h.settle(tester, frames: 20);
    await shot(tester, 'saga_map');
    await h.tap(tester, 'story-loom');
    await h.settle(tester, frames: 20);
    await shot(tester, 'saga_nib');
    expect(find.text('Nib'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the end, with a happy Nib', (tester) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, game(heard: 13, level: 20));
    SagaPage.open(
      tester.element(find.byType(Scaffold).first),
      Saga.scenes.last,
    ).ignore();
    await h.settle(tester, frames: 20);
    await shot(tester, 'saga_end');
    for (final _ in Saga.scenes.last.lines) {
      await tester.tap(key('saga-line'));
      await h.settle(tester, frames: 10);
    }
    await tester.pump(const Duration(seconds: 2));
    await h.settle(tester, frames: 20);
    expect(SagaRules.over(h.game), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the diary tells it again, for nothing', (tester) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, game(heard: 5));
    showModalBottomSheet<void>(
      context: tester.element(find.byType(Scaffold).first),
      isScrollControlled: true,
      builder: (_) => const DiarySheet(),
    ).ignore();
    await h.settle(tester, frames: 20);
    await shot(tester, 'saga_diary');
    final stars = h.game.stars;
    await h.tap(tester, 'story-0');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'saga-skip');
    await h.settle(tester, frames: 20);
    expect(h.game.islands.saga, 5);
    expect(h.game.stars, stars);
    expect(key('story-so-far'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (w, tall) in [(320.0, 570.0), (411.0, 890.0), (800.0, 1280.0)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits ${w.toInt()} dp, text x$scale', (tester) async {
        await tester.runAsync(loadFonts);
        final h = await open(
          tester,
          game(heard: 3),
          width: w,
          height: tall,
          textScale: scale,
          still: true,
        );
        for (final s in Saga.scenes) {
          SagaPage.open(
            tester.element(find.byType(Scaffold).first),
            s,
            again: true,
          ).ignore();
          await h.settle(tester, frames: 4);
          for (final (_, text) in s.lines) {
            final screen = Offset.zero & Size(w, tall);
            final r = tester.getRect(key('saga-line'));
            expect(screen.contains(r.bottomRight), isTrue, reason: text);
            expect(screen.contains(r.topLeft), isTrue, reason: text);
            final cut = [
              for (final el
                  in find
                      .descendant(
                        of: key('saga'),
                        matching: find.byType(RichText),
                      )
                      .evaluate())
                if (el.renderObject case final RenderParagraph p
                    when p.didExceedMaxLines)
                  p.text.toPlainText(),
            ];
            expect(cut, isEmpty, reason: text);
            expect(tester.takeException(), isNull, reason: text);
            await tester.tap(key('saga-line'));
            await h.settle(tester, frames: 4);
          }
          expect(key('saga'), findsNothing, reason: s.id);
        }
      });
    }
  }
}
