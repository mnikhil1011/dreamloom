// The folk and their favours (1.9), touched and in pictures
// (docs/screens15/ with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/config/folk.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/saga.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/folk.dart';
import 'package:dreamloom/game/model/folk_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/trade_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';
import '../world/world_test_utils.dart';
import 'dunes_test_utils.dart';
import 'garden_test_utils.dart';
import 'sea_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));

  /// Everybody has done [done] favours, and what they ask now is done too
  /// when [ready].
  GameState save(IslandId? id, int done, {bool ready = false}) {
    final s = switch (id) {
      IslandId.sleepsea => atSea(seaMid),
      IslandId.stargarden => inGarden(gardenMid),
      IslandId.dunes => inDunes(dunesMid),
      null => inDunes(dunesMid, there: false),
    };
    final met = s
        .copyWith(
          growth: s.growth.copyWith(town: 12),
          venues: s.venues.copyWith(shows: 40, cheers: 200, drops: 90),
          islands: s.islands.copyWith(
            visited: {...IslandId.values},
            // Told to the end: a story would come before a favour.
            saga: Saga.scenes.length,
            trade: TradeState(
              made: const [90, 90, 90, 90],
              levels: const [6, 6, 6, 6],
              stock: const [9, 9, 9, 9],
              seen: [
                0,
                s.islands.sea.dives + s.islands.sea.tripsDone,
                s.islands.garden.harvests,
                s.islands.dunes.loads,
              ],
            ),
          ),
        )
        .withStation(StationId.well, s.well.copyWith(level: 5, keeper: true))
        .withStation(StationId.post, s.post.copyWith(level: 5, keeper: true));
    final folk = met.copyWith(
      islands: met.islands.copyWith(
        folk: [for (final _ in Folk.values) FolkState(done: done)],
      ),
    );
    return folk.copyWith(
      islands: folk.islands.copyWith(
        folk: [
          for (final f in Folk.values)
            FolkState(
              done: done,
              base:
                  FolkRules.count(folk, FolkRules.favour(folk, f)) -
                  (ready ? FolkRules.favour(folk, f).amount : 0),
            ),
        ],
      ),
    );
  }

  Future<AppHarness> open(
    WidgetTester tester,
    GameState s, {
    double width = 360,
    double height = 760,
    double textScale = 1,
    bool pictures = false,
  }) async {
    final bank = pictures ? testBank(decodeScale: 0.5) : null;
    if (bank != null) await preloadTown(tester, bank, s);
    final h = AppHarness(
      save: s,
      asIs: true,
      sprites: bank == null ? null : () => bank,
    );
    await h.pump(tester, width: width, height: height, textScale: textScale);
    // The keeper's line lies over the scene for a while.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  Folk at(IslandId? id) => switch (id) {
    IslandId.sleepsea => Folk.mossback,
    IslandId.stargarden => Folk.ondo,
    IslandId.dunes => Folk.grain,
    null => Folk.dewey,
  };

  for (final id in IslandId.values) {
    for (final (done, ready) in [(0, false), (8, true)]) {
      testWidgets('${id.name}, after $done favours', (tester) async {
        await tester.runAsync(loadFonts);
        final h = await open(tester, save(id, done, ready: ready));
        await shot(tester, 'folk_${id.name}_$done');
        await h.tap(tester, 'folk-${at(id).name}');
        await h.settle(tester, frames: 15);
        expect(key('folk-card'), findsOneWidget);
        await shot(tester, 'folk_${id.name}_${done}_card');
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final done in [0, 8]) {
    testWidgets('the town, after $done favours', (tester) async {
      await tester.runAsync(loadFonts);
      final h = await open(
        tester,
        save(null, done, ready: done > 0),
        height: 800,
        pictures: true,
      );
      h.world.home.flyTo(TownMap.well, zoom: 1, duration: Duration.zero);
      await h.settle(tester, frames: 20);
      await shot(tester, 'folk_town_$done');
      expect(key('folk-dewey'), findsOneWidget);
      h.world.home.flyTo(TownMap.post, zoom: 1, duration: Duration.zero);
      await h.settle(tester, frames: 20);
      await shot(tester, 'folk_post_$done');
      expect(key('folk-pell'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('done, thanked, and the keepsake is shown', (tester) async {
    await tester.runAsync(loadFonts);
    final h = await open(tester, save(IslandId.sleepsea, 3, ready: true));
    final stars = h.game.stars;
    await h.tap(tester, 'folk-mossback');
    await h.settle(tester, frames: 15);
    await h.tap(tester, 'folk-done');
    await tester.pump(const Duration(seconds: 2));
    await h.settle(tester, frames: 15);
    expect(FolkRules.of(h.game, Folk.mossback).done, 4);
    expect(h.game.stars, stars + FolkBook.chapterReward.stars);
    expect(find.text('The whale’s nightlight'), findsOneWidget);
    await shot(tester, 'folk_thanks');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Go sails to where the favour is done', (tester) async {
    // Ondo's second favour is pearls from the Sleepsea.
    final h = await open(tester, save(IslandId.stargarden, 1));
    await h.tap(tester, 'folk-ondo');
    await h.settle(tester, frames: 15);
    await h.tap(tester, 'folk-go');
    await tester.pump(const Duration(milliseconds: 500));
    await h.settle(tester, frames: 40);
    expect(h.game.islands.place, IslandId.sleepsea);
    expect(key('folk-card'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (w, tall) in [(320.0, 570.0), (411.0, 890.0), (800.0, 1280.0)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits ${w.toInt()} dp, text x$scale', (tester) async {
        await tester.runAsync(loadFonts);
        for (final id in IslandId.values) {
          final h = await open(
            tester,
            save(id, 2),
            width: w,
            height: tall,
            textScale: scale,
          );
          final name = 'folk-${at(id).name}';
          final screen = Offset.zero & Size(w, tall);
          final r = tester.getRect(key(name));
          expect(screen.contains(r.topLeft), isTrue, reason: '$id $r');
          expect(screen.contains(r.bottomRight), isTrue, reason: '$id $r');
          expect(
            r
                .deflate(8)
                .overlaps(
                  tester.getRect(key('landmark-${id.name}')).deflate(8),
                ),
            isFalse,
            reason: '$id: the bubble covers the landmark',
          );
          await h.tap(tester, name);
          await h.settle(tester, frames: 15);
          expect(key('folk-card'), findsOneWidget, reason: '$id');
          final cut = [
            for (final el
                in find
                    .descendant(
                      of: key('folk-card'),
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
