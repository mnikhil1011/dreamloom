// 1.8 round B made the sprites wider, for their shadows: on the cards and
// the storybook pages the buildings stood at the left edge.
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/ui/home/chapter_page.dart';
import 'package:dreamloom/ui/home/goal_card.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

void main() {
  setUp(() => IslandPic.shapes = loadManifest());
  tearDown(() => IslandPic.shapes = null);

  testWidgets('buildings and people stand in the middle of their pictures', (
    tester,
  ) async {
    final g = quietGame();
    final names = {
      for (final c in Goals.chapters) c.picture,
      for (final d in Goals.chain) GoalCard.picture(g, d),
    }.where((n) => n.contains('/') && !n.startsWith('p'));
    expect(names.length, greaterThan(10));
    for (final n in names) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: IslandPic(n, height: 160))),
      );
      final i = IslandPic.shapes![n.split('#').first.split('/').last]!;
      // Short shadows: the whole picture shows (it has no size in a test).
      final width = IslandPic.townPic(n) == null
          ? 160 * i.width / i.height
          : tester.getSize(find.byType(IslandPic)).width;
      final foot = i.anchor.dx * 160 / i.height;
      expect(foot / width, closeTo(0.5, 0.06), reason: n);
    }
  });

  testWidgets('the bakery page and its card', (tester) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final page = Goals.chapters.indexWhere(
      (c) => c.picture == 'venues/bakery_1_on',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('screen'),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ChapterPage(number: page),
                const SizedBox(
                  width: 48,
                  child: IslandPic('venues/bakery_1_on', height: 44),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await settleReal(tester, ms: 500);
    await capture(tester, const Key('screen'), 'bakery_page');
    expect(tester.takeException(), isNull);
  });
}
