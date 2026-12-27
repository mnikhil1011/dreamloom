// The landmarks of the trade ring (1.9), touched and in pictures
// (docs/screens15/ with CAPTURE_SCREENSHOTS=1).
import 'dart:async';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/trade.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/trade_state.dart';
import 'package:dreamloom/ui/islands/island_status.dart';
import 'package:dreamloom/ui/islands/world_map.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'dunes_test_utils.dart';
import 'garden_test_utils.dart';
import 'sea_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));

  GameState on(IslandId? id) => switch (id) {
    IslandId.sleepsea => atSea(seaMid),
    IslandId.stargarden => inGarden(gardenMid),
    IslandId.dunes => inDunes(dunesMid),
    null => inDunes(dunesMid, there: false),
  };

  /// All landmarks at [level] with [stock] of every good.
  GameState save(IslandId? id, int level, double stock) {
    final s = on(id);
    return s.copyWith(
      islands: s.islands.copyWith(
        visited: {...IslandId.values},
        trade: TradeState(
          stock: [stock, stock, stock, stock],
          levels: [level, level, level, level],
          seen: [
            0,
            s.islands.sea.dives + s.islands.sea.tripsDone,
            s.islands.garden.harvests,
            s.islands.dunes.loads,
          ],
        ),
      ),
    );
  }

  Future<AppHarness> open(
    WidgetTester tester,
    IslandId? id,
    int level, {
    double stock = 2,
    double width = 360,
    double height = 760,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    final h = AppHarness(save: save(id, level, stock), asIs: true);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: reduceMotion,
    );
    return h;
  }

  Future<void> map(WidgetTester tester, AppHarness h) async {
    unawaited(WorldMapPage.open(tester.element(find.byType(Scaffold).first)));
    await h.settle(tester, frames: 20);
  }

  /// Waits until the keeper has said the line that lies over the scene.
  Future<void> quiet(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    expect(key('keeper-line'), findsNothing);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  for (final id in IslandId.values) {
    for (final (level, stock) in [(0, 9.0), (6, 2.0), (16, 40.0), (45, 9.0)]) {
      testWidgets('${id.name}, landmark at $level', (tester) async {
        await tester.runAsync(loadFonts);
        await open(tester, id, level, stock: stock);
        await shot(tester, 'mark_${id.name}_$level');
        expect(key('landmark-${id.name}'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final (level, stock) in [(0, 9.0), (8, 2.0), (30, 40.0)]) {
    testWidgets('the map, landmarks at $level', (tester) async {
      await tester.runAsync(loadFonts);
      final h = await open(tester, null, level, stock: stock);
      await map(tester, h);
      await shot(tester, 'mark_map_$level');
      expect(key('landmark-town'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the first tap says what it is, the next ones light it', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, IslandId.sleepsea, 0, stock: 20);
    int level() => TradeRules.level(h.game, IslandId.sleepsea);
    await quiet(tester);
    await h.tap(tester, 'landmark-sleepsea');
    await h.settle(tester, frames: 15);
    expect(key('landmark-bubble'), findsOneWidget);
    await shot(tester, 'mark_bubble');
    expect(level(), 0);
    await h.tap(tester, 'landmark-light');
    await h.settle(tester, frames: 15);
    expect(level(), 1);
    expect(key('landmark-bubble'), findsNothing);
    await h.tap(tester, 'landmark-sleepsea');
    await tester.pump(const Duration(milliseconds: 200));
    expect(level(), 2);
    expect(find.text('+4%'), findsOneWidget);
    expect(key('landmark-bubble'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('short of goods, it takes the player where they are made', (
    tester,
  ) async {
    final h = await open(tester, IslandId.stargarden, 3);
    await h.tap(tester, 'landmark-stargarden');
    await h.settle(tester, frames: 15);
    expect(key('landmark-light'), findsNothing);
    await h.tap(tester, 'landmark-go');
    await tester.pump(const Duration(milliseconds: 500));
    expect(key('travel-cargo'), findsOneWidget);
    await h.settle(tester, frames: 40);
    expect(h.game.islands.place, IslandId.sleepsea);
    expect(key('landmark-bubble'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Great Loom is mended on the map', (tester) async {
    final h = await open(tester, null, 0, stock: 9);
    await map(tester, h);
    await h.tap(tester, 'great-loom');
    await h.settle(tester, frames: 15);
    await h.tap(tester, 'landmark-light');
    await h.settle(tester, frames: 15);
    expect(TradeRules.level(h.game, null), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a landmark that can be lit counts as something to do', (
    tester,
  ) async {
    int ready(double stock) =>
        PlaceStatus.of(save(null, 2, stock), IslandId.sleepsea, appStart).ready;
    expect(ready(9), ready(0) + 1);
  });

  // The new things at every size, with nothing cut.
  for (final (w, tall) in [(320.0, 570.0), (411.0, 890.0), (800.0, 1280.0)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits ${w.toInt()} dp, text x$scale', (tester) async {
        await tester.runAsync(loadFonts);
        for (final id in [...IslandId.values, null]) {
          final h = await open(
            tester,
            id,
            12,
            width: w,
            height: tall,
            textScale: scale,
            reduceMotion: true,
          );
          if (id == null) {
            await map(tester, h);
          } else {
            await quiet(tester);
          }
          final medal = key('landmark-${id?.name ?? 'town'}');
          final screen = Offset.zero & Size(w, tall);
          final r = tester.getRect(medal);
          expect(screen.contains(r.topLeft), isTrue, reason: '$id $r');
          expect(screen.contains(r.bottomRight), isTrue, reason: '$id $r');
          expect(r.width, greaterThanOrEqualTo(48));
          await h.tap(tester, 'landmark-${id?.name ?? 'town'}');
          await h.settle(tester, frames: 15);
          expect(key('landmark-bubble'), findsOneWidget, reason: '$id');
          final cut = [
            for (final el
                in find
                    .descendant(
                      of: key('landmark-bubble'),
                      matching: find.byType(RichText),
                    )
                    .evaluate())
              if (el.renderObject case final RenderParagraph p
                  when p.didExceedMaxLines)
                p.text.toPlainText(),
          ];
          expect(cut, isEmpty, reason: '$id');
          expect(tester.takeException(), isNull, reason: '$id');
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  }
}
