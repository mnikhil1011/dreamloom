// 1.8: "I can't see what the worker actually does" (the owner, playing it).
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  test('everyone who can be hired has a job in words, each their own', () {
    final ids = [...keeperStations, StationId.looms];
    for (final id in ids) {
      expect(Stations.keeperWork[id], isNotNull, reason: id.name);
      expect(Stations.keeperWork[id]!.length, lessThanOrEqualTo(28));
    }
    expect({for (final id in ids) Stations.keeperWork[id]}.length, ids.length);
  });

  testWidgets('the offer on a building says what they will do', (tester) async {
    final g = quietGame(dreamlight: 1e4);
    final h = AppHarness(
      save: g.copyWith(
        unlocked: {...g.unlocked, 'post', 'postmaster', 'loom_helper'},
      ),
    );
    await h.pump(tester, width: 360, height: 800);
    for (final (sprite, words) in [
      ('well', 'Draws moonlight for you'),
      ('loom_0', 'Spins dreams for you'),
      ('post', 'Sends out dreams for you'),
    ]) {
      h.world.openCard(sprite);
      await h.settle(tester);
      expect(find.text(words), findsOneWidget, reason: sprite);
      h.world.widget.home.select(null);
      await h.settle(tester);
    }
  });

  for (final (width, scale) in [(411.0, 1.0), (320.0, 1.5)]) {
    testWidgets('the Helpers tab says it too, and what training gives, '
        '$width dp x$scale', (tester) async {
      final g = quietGame(dreamlight: 1e4);
      final h = AppHarness(
        save: g
            .copyWith(unlocked: {...g.unlocked, 'post', 'postmaster', 'works'})
            .withStation(
              StationId.well,
              g.well.copyWith(keeper: true, keeperLevel: 1),
            ),
        asIs: true,
      );
      await h.pump(tester, width: width, textScale: scale);
      await h.openTab(tester, 'Helpers');
      await h.settle(tester);
      expect(find.text('Draws moonlight for you'), findsOneWidget);
      expect(find.text('Train: x1.2'), findsOneWidget);
      await h.scrollTo(tester, find.byKey(const Key('keeper-work-post')));
      expect(find.text('Sends out dreams for you'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
