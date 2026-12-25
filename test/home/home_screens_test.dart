// Captures the home screens to docs/screens15/ (1.4; docs/screens13/ is
// kept as the 1.3 "before") with
// CAPTURE_SCREENSHOTS=1 (1080x2400: 360x800 dp at 3x). Without it the
// same scenes still run as checks.
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

const _screen = Key('screen');

Future<AppHarness> _open(WidgetTester tester, GameState save) async {
  // The daily chest is claimed: no pop-up over the town.
  save = Engine.claimChest(save, appStart).copyWith(stars: save.stars);
  await tester.runAsync(loadFonts);
  final bank = testBank(decodeScale: 0.5);
  await preloadTown(tester, bank, save);
  final h = AppHarness(save: save, asIs: true, sprites: () => bank);
  await h.pump(tester, width: 360, height: 800);
  // Luma's portrait and any story art.
  await settleReal(tester, ms: 400);
  await h.settle(tester, frames: 20);
  return h;
}

GameState _fresh({bool introSeen = true}) {
  final g = GameState.initial(appStart.millisecondsSinceEpoch);
  return g.copyWith(
    hintsSeen: {if (introSeen) 'intro'},
    lastSeenMs: appStart.millisecondsSinceEpoch,
  );
}

void main() {
  testWidgets('home at game start', (tester) async {
    final g = Engine.skipTutorial(
      _fresh(),
      appStart,
    ).copyWith(seenLessons: {for (final l in Lessons.all) l.id});
    await _open(tester, GoalRules.tick(g));
    expect(find.byKey(const Key('goal-card')), findsOneWidget);
    await capture(tester, _screen, 'home_start');
  });

  testWidgets('after 10 minutes: the Loomworks is open', (tester) async {
    final g = playedFor(const Duration(minutes: 10));
    expect(g.unlocked, contains('works'));
    final h = await _open(tester, g);
    final w = tester.state<WorldHomeState>(find.byType(WorldHome));
    h.c.setTab(0);
    // Between the square and the Loomworks.
    final a = TownMap.centreOf(DistrictId.square);
    final b = TownMap.centreOf(DistrictId.works);
    w.widget.home.flyTo(
      WorldPoint(a.x + (b.x - a.x) * 0.8, a.z + (b.z - a.z) * 0.8),
      zoom: 0.78,
    );
    await h.settle(tester);
    await capture(tester, _screen, 'loomworks_10min');
  });

  testWidgets('a station card', (tester) async {
    final g = playedFor(const Duration(minutes: 6));
    final h = await _open(tester, g);
    final w = tester.state<WorldHomeState>(find.byType(WorldHome));
    w.openCard('post');
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('station-panel')), findsOneWidget);
    await settleReal(tester, ms: 400);
    await tester.pump(const Duration(milliseconds: 50));
    await capture(tester, _screen, 'station_card');
  });

  testWidgets('tutorial step 1', (tester) async {
    final h = await _open(tester, _fresh());
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    // Once the town's pictures are in.
    for (var i = 0; i < 20 && guide.playing.isEmpty; i++) {
      await settleReal(tester, ms: 100);
      await h.play(tester, const Duration(milliseconds: 500));
    }
    expect(guide.playing, 'tut-0');
    await tester.pump(const Duration(seconds: 4));
    await h.settle(tester);
    await capture(tester, _screen, 'tutorial_step1');
  });

  testWidgets('a lesson', (tester) async {
    final played = playedFor(const Duration(minutes: 10));
    final g = played.copyWith(
      seenLessons: {...played.seenLessons}..remove('works'),
    );
    final h = await _open(tester, g);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    await h.play(tester, LumaGuideState.lessonHold);
    expect(guide.playing, 'lesson-works');
    await tester.pump(const Duration(seconds: 5));
    await h.settle(tester);
    await capture(tester, _screen, 'lesson');
  });

  testWidgets('welcome back', (tester) async {
    final away = appStart.subtract(const Duration(hours: 2));
    // 15 minutes in, the first loom helper spins while away (1.4 pacing:
    // at 10 the keepers run the well and the Post, but no loom).
    final g = playedFor(const Duration(minutes: 15), end: away);
    final h = await _open(tester, g);
    expect(find.byKey(const Key('welcome-back')), findsOneWidget);
    await h.settle(tester, frames: 30);
    await capture(tester, _screen, 'welcome_back');
  });
}
