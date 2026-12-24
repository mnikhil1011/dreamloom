import 'dart:io';

import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/ui/guide/how_things_work.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

/// 1.6: the "i" beside the currency row explains everything, any time.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  testWidgets('the i opens the guide; a currency opens its card, and Show '
      'me closes it all and goes to the map', (tester) async {
    final h = AppHarness(save: playedFor(const Duration(minutes: 40)));
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester, frames: 10);
    await h.tap(tester, 'guide-button');
    await h.settle(tester, frames: 20);
    expect(key('game-guide'), findsOneWidget);
    expect(
      tester.widget<Badge>(key('guide-new-moonlight')).isLabelVisible,
      isTrue,
    );
    await h.tap(tester, 'guide-moonlight');
    await h.settle(tester, frames: 20);
    expect(key('resource-moonlight'), findsOneWidget);
    expect(key('resource-amount'), findsOneWidget);
    expect(h.game.hintsSeen, contains(Resource.moonlight.guideHint));
    await h.scrollTo(tester, key('resource-show-me'));
    await h.tap(tester, 'resource-show-me');
    await h.settle(tester, frames: 20);
    expect(key('game-guide'), findsNothing);
    expect(key('resource-moonlight'), findsNothing);
  });

  testWidgets('it glows for a new currency until it is opened', (tester) async {
    final h = AppHarness(
      save: quietGame().copyWith(moonstones: 3, dawnCount: 1),
    );
    await h.pump(tester);
    final ring = find.descendant(
      of: key('guide-button'),
      matching: key('pulse-ring'),
    );
    expect(ring, findsOneWidget);
    await h.tap(tester, 'guide-button');
    await h.settle(tester, frames: 20);
    await tester.tapAt(const Offset(10, 10));
    await h.settle(tester, frames: 20);
    expect(ring, findsNothing);
  });

  testWidgets('how things work: only what the player has met', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.tap(tester, 'guide-button');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'guide-tab-how');
    await h.settle(tester, frames: 20);
    expect(key('guide-how-flow'), findsOneWidget);
    expect(key('guide-how-moon_tree'), findsNothing);
    expect(key('guide-how-islands'), findsNothing);
    await h.tap(tester, 'guide-how-flow');
    await h.settle(tester, frames: 20);
    expect(find.byType(FlowDrawing), findsOneWidget);
    expect(h.game.hintsSeen, contains(howTo('flow').hint));
  });

  testWidgets('the ? on a station card says its line again', (tester) async {
    final h = AppHarness(save: playedFor(const Duration(minutes: 40)));
    await h.pump(tester);
    h.c.dismissChest();
    h.world.openCard('well');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'how-to-flow');
    await h.settle(tester, frames: 20);
    expect(key('how-flow'), findsOneWidget);
  });

  for (final (w, ht, scale) in const [
    (320.0, 568.0, 1.0),
    (320.0, 568.0, 2.0),
    (411.0, 860.0, 1.6),
    (800.0, 1280.0, 1.3),
  ]) {
    testWidgets('the guide fits ${w.round()}x${ht.round()} at $scale', (
      tester,
    ) async {
      final h = AppHarness(save: playedFor(const Duration(minutes: 90)));
      await h.pump(tester, width: w, height: ht, textScale: scale);
      h.c.dismissChest();
      await h.settle(tester, frames: 10);
      await h.tap(tester, 'guide-button');
      await h.settle(tester, frames: 20);
      expect(tester.takeException(), isNull);
      await h.tap(tester, 'guide-tab-how');
      await h.settle(tester, frames: 20);
      for (final x in howThingsWork.where((x) => x.draw.isNotEmpty)) {
        if (!x.known(h.game)) continue;
        await h.scrollTo(tester, key('guide-how-${x.id}'));
        await h.tap(tester, 'guide-how-${x.id}');
        await h.settle(tester, frames: 12);
        expect(tester.takeException(), isNull, reason: x.id);
      }
    });
  }

  group('every system has its line', () {
    test('ids are unique, lines short, drawings three to five steps', () {
      expect(
        howThingsWork.map((h) => h.id).toSet().length,
        howThingsWork.length,
      );
      for (final h in howThingsWork) {
        expect(h.line.length, inInclusiveRange(30, 170), reason: h.id);
        if (h.draw.isNotEmpty) {
          expect(h.draw.length, inInclusiveRange(3, 5), reason: h.id);
        }
      }
    });

    test('every station and every unlock has one', () {
      for (final s in StationId.values) {
        expect(howTo(howToOfStation(s)).title, isNotEmpty);
      }
      const covered = {
        'well': 'flow',
        'loom': 'flow',
        'post': 'flow',
        'loom_helper': 'keepers',
        'well_keeper': 'keepers',
        'postmaster': 'keepers',
        'library': 'research',
        'gate': 'dawn',
      };
      for (final u in Unlocks.schedule) {
        expect(
          howThingsWork.map((h) => h.id),
          contains(covered[u.id] ?? u.id),
          reason: u.id,
        );
      }
    });

    test('what the shards card says is what the engine does', () {
      // Shards are spent in one place only: the Moon Tree.
      final spends = [
        for (final f in Directory('lib/game/engine').listSync())
          if (f is File && f.readAsStringSync().contains('shards: s.shards -'))
            f.uri.pathSegments.last,
      ];
      expect(spends, ['moon_tree.dart']);
      expect(Resource.shards.use, contains('Moon Tree'));
    });
  });
}
