import 'dart:math' as math;

import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/music_service.dart';
import 'package:dreamloom/ui/guide/guide_overlay.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:dreamloom/ui/home/sprite_source.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Records what the controller asks of the music.
class RecordingMusic extends MusicService {
  RecordingMusic() : super(players: FakeLoopPlayer.new, autoTick: false);

  final calls = <String>[];

  @override
  Future<void> start({int layers = 1, bool harbour = false, String? place}) {
    calls.add('start $layers${harbour ? ' harbour' : ''}');
    return super.start(layers: layers, harbour: harbour, place: place);
  }

  @override
  void setLayers(int n, {Duration fade = MusicService.layerFade}) {
    calls.add('layers $n');
    super.setLayers(n, fade: fade);
  }

  @override
  void setHarbour(bool over) {
    calls.add('harbour $over');
    super.setHarbour(over);
  }

  @override
  void duck({double seconds = 2}) {
    calls.add('duck');
    super.duck(seconds: seconds);
  }
}

/// A new player who has seen the opening story.
GameState _afterIntro() {
  final g = GameState.initial(appStart.millisecondsSinceEpoch);
  return Engine.claimChest(g, appStart).copyWith(
    hintsSeen: {'intro'},
    lastSeenMs: appStart.millisecondsSinceEpoch,
    stars: 0,
  );
}

/// The guide's cut-out, in global coordinates.
Rect? _hole(WidgetTester tester) {
  final f = find.byType(GuideOverlay);
  final o = tester.state<GuideOverlayState>(f.first);
  final t = o.target;
  if (t == null) return null;
  return t.shift(tester.getTopLeft(f.first));
}

Offset _onScreen(WidgetTester tester, AppHarness h, String id) =>
    tester.getTopLeft(find.byKey(const Key('world-home'))) +
    h.world.screenOf(id)!;

/// A mission to save up for, so nothing is there to do right now.
final _saving = Goals.chain.indexWhere((d) => d.text == 'Build the last loom');

void main() {
  test('sprite quality follows the phone', () {
    const gb = 1 << 30;
    expect(
      DeviceQuality.pick(sdk: 24, totalRam: 4 * gb, lowRam: false),
      SpriteQuality.low,
    );
    expect(
      DeviceQuality.pick(sdk: 33, totalRam: 2 * gb, lowRam: false),
      SpriteQuality.low,
    );
    expect(
      DeviceQuality.pick(sdk: 33, totalRam: 8 * gb, lowRam: true),
      SpriteQuality.low,
    );
    expect(
      DeviceQuality.pick(sdk: 33, totalRam: 4 * gb, lowRam: false),
      SpriteQuality.normal,
    );
    expect(
      DeviceQuality.pick(sdk: 34, totalRam: 8 * gb, lowRam: false),
      SpriteQuality.high,
    );
  });

  testWidgets('the opening story plays once', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    // Not before the first loom's dream lies on the porch (1.9).
    expect(find.byKey(const Key('intro-story')), findsNothing);
    h.c.tapWell();
    await h.play(tester, const Duration(seconds: 5));
    expect(find.byKey(const Key('intro-story')), findsNothing);
    h.c.tapLoom(0);
    await h.play(tester, const Duration(seconds: 8));
    expect(find.byKey(const Key('intro-story')), findsOneWidget);
    await h.skipIntro(tester);
    expect(find.byKey(const Key('intro-story')), findsNothing);
    expect(h.game.hintsSeen, contains(GameController.introHint));
    // Next launch: straight to Luma's first step.
    final saved = h.game;
    await tester.pumpWidget(const SizedBox());
    final again = AppHarness(save: saved, asIs: true);
    await again.pump(tester);
    expect(find.byKey(const Key('intro-story')), findsNothing);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    expect(guide.playing, startsWith('tut-2'));
  });

  testWidgets('tutorial steps circle the right things', (tester) async {
    final h = AppHarness(save: _afterIntro(), asIs: true);
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    // Step 1: the Moon Well.
    expect(guide.playing, 'tut-0');
    expect(_hole(tester)!.contains(_onScreen(tester, h, 'well')), isTrue);
    await h.followLuma(tester, taps: 2);
    expect(h.game.tutorialStep, 1);
    // Step 2: the loom, once the bucket is up (the well until then).
    expect(guide.playing, startsWith('tut-1'));
    await h.play(tester, const Duration(seconds: 6));
    expect(h.game.well.stock, greaterThan(0));
    expect(_hole(tester)!.contains(_onScreen(tester, h, 'loom_0')), isTrue);
    await h.followLuma(tester);
    expect(h.game.tutorialStep, 2);
    // Step 3 waits for the Dream Post: Luma says so without blocking.
    expect(guide.playing, 'tut-2-wait');
    expect(find.byKey(const Key('luma-wait')), findsOneWidget);
    // Skip ends it for good.
    h.c.skipTutorial();
    await h.settle(tester);
    expect(h.game.tutorialStep, GameState.tutorialDone);
  });

  testWidgets('each station opens its card and buys there', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 1e6), cardMore: true);
    await h.pump(tester);
    for (final (id, level) in [
      ('well', () => h.game.well.level),
      ('loom_0', () => h.game.looms[0].level),
      ('post', () => h.game.post.level),
    ]) {
      // 1.4: the upgrade badge opens the card (a tap runs the station).
      expect(await h.openCard(tester, id), isTrue);
      expect(find.byKey(Key('card-$id')), findsOneWidget, reason: id);
      final before = level();
      await h.tap(tester, 'card-up-x1');
      expect(level(), before + 1, reason: id);
      await h.tap(tester, 'card-up-x10');
      // Ten, or up to the next look.
      expect(
        level(),
        math.min(before + 11, Tiers.nextLevel(before + 1)! - 1),
        reason: id,
      );
      await h.tap(tester, 'card-close');
      expect(find.byKey(const Key('station-panel')), findsNothing);
    }
  });

  testWidgets('a lesson plays when one is due, then counts as seen', (
    tester,
  ) async {
    final g = quietGame(dreamlight: 10).copyWith(
      seenLessons: {for (final l in Lessons.all) l.id}..remove('works'),
      unlocked: {...quietGame().unlocked, 'works'},
      // A mission to save up for: nothing to do right now.
      venues: quietGame().venues.copyWith(goal: _saving),
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    // After the mission within reach had its time (1.8).
    await h.play(tester, LumaGuideState.lessonHold);
    expect(guide.playing, 'lesson-works');
    expect(Engine.lessonDue(h.game, h.clock.now())?.id, 'works');
    expect(_hole(tester), isNotNull);
    await h.followLuma(tester, taps: 8);
    expect(h.game.seenLessons, contains('works'));
    expect(guide.playing, isEmpty);
  });

  testWidgets('a district opening rolls back its mist', (tester) async {
    final base = quietGame(dreamlight: 10);
    final h = AppHarness(save: base.copyWith(totalEarned: 100));
    await h.pump(tester);
    final mist = h.world.town.scene.mists.where((m) => m.id == 'works');
    expect(mist.single.revealing, isFalse);
    h.c.debugSetGame(h.game.copyWith(unlocked: {...h.game.unlocked, 'works'}));
    await h.settle(tester, frames: 4);
    expect(mist.single.revealing, isTrue);
    expect(find.byKey(const Key('district-revealed')), findsOneWidget);
  });

  testWidgets('the music follows the town', (tester) async {
    final music = RecordingMusic();
    final h = AppHarness(save: quietGame(dreamlight: 10), music: music);
    await h.pump(tester);
    expect(music.started, isTrue);
    expect(music.calls.first, startsWith('start 1'));
    // Settings: Music off silences the stems, Sound stays.
    h.c.updateSettings((s) => s.copyWith(music: false));
    expect(music.musicEnabled, isFalse);
    expect(music.soundEnabled, isTrue);
    // The Loomworks opening adds a layer.
    h.c.debugSetGame(h.game.copyWith(dreamlight: 1e9));
    h.c.buildPlot(Roster.byId['works']!);
    await h.play(tester, const Duration(seconds: 61));
    expect(h.game.unlocked, contains('works'));
    expect(music.calls, contains('layers 2'));
    // A move to another town ducks it.
    h.c.debugSetGame(
      h.game.copyWith(
        growth: h.game.growth.copyWith(town: 40),
        unlocked: {...h.game.unlocked, 'gate'},
      ),
    );
    await h.c.moveTown(1);
    expect(music.calls, contains('duck'));
  });
}
