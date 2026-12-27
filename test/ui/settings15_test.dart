// The 1.5 settings: each one does something, and is still set after a
// restart.
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/music_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  test('every setting survives a save and load', () {
    const st = Settings(
      soundVolume: 0.25,
      musicVolume: 0.5,
      reducedMotion: true,
      batterySaver: true,
      largerText: true,
      confirmSpend: false,
      notifyAsked: true,
      notifyStorage: true,
      notifyTries: true,
      notifyEvents: true,
      notifyFriends: true,
      notifyTown: true,
      notifyIslands: true,
      notifyChest: true,
    );
    final g = GameState.fromJson(quietGame().copyWith(settings: st).toJson());
    expect(g.settings.toJson(), st.toJson());
  });

  test('volumes scale the music and the ambience on their own', () async {
    final m = MusicService(players: FakeLoopPlayer.new, autoTick: false);
    await m.start();
    m.setVolumes(music: 0.5, sound: 0);
    m.advance(5);
    expect(m.volumeOf('stem0'), closeTo(MusicService.stemVolume / 2, 1e-9));
    expect(m.volumeOf('crickets'), 0);
    m.setVolumes(music: 0, sound: 1);
    m.advance(5);
    expect(m.volumeOf('stem0'), 0);
    expect(m.volumeOf('crickets'), closeTo(0.5, 1e-9));
    await m.dispose();
  });

  testWidgets('sliders reach the audio services', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    // The far left end: silent.
    final s = tester.getRect(key('set-sound-volume'));
    await tester.tapAt(Offset(s.left + 24, s.center.dy));
    await h.settle(tester);
    expect(h.game.settings.soundVolume, lessThan(0.1));
    final audio = h.container.read(servicesProvider).audio as FakeAudio;
    expect(audio.volume, h.game.settings.soundVolume);
  });

  testWidgets('reduced motion and larger text reach every screen', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    final before = MediaQuery.of(tester.element(key('nav')));
    expect(before.textScaler.scale(10), 10);
    h.c.updateSettings(
      (s) => s.copyWith(reducedMotion: true, largerText: true),
    );
    await tester.pump();
    // A sheet, above the home screen.
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    final mq = MediaQuery.of(tester.element(key('set-sound')));
    expect(mq.disableAnimations, isTrue);
    expect(mq.textScaler.scale(10), closeTo(12, 1e-6));
  });

  group('a big spend asks first', () {
    testWidgets('no keeps the stars, yes spends them', (tester) async {
      final h = AppHarness(save: quietGame().copyWith(stars: 100));
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.tap(tester, 'boost-stars-go');
      expect(key('spend-dialog'), findsOneWidget);
      await tester.tap(key('spend-no'));
      await h.settle(tester);
      expect(h.game.stars, 100);
      await h.tap(tester, 'boost-stars-go');
      await tester.tap(key('spend-yes'));
      await h.settle(tester);
      expect(h.game.stars, 100 - Balance.boostStarCost);
      expect(h.game.settings.confirmSpend, isTrue);
    });

    testWidgets('"Don\'t ask again" is remembered', (tester) async {
      final h = AppHarness(save: quietGame().copyWith(stars: 100));
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.tap(tester, 'boost-stars-go');
      await tester.tap(key('spend-never'));
      await tester.pump();
      await tester.tap(key('spend-yes'));
      await h.settle(tester);
      expect(h.game.settings.confirmSpend, isFalse);
      await h.tap(tester, 'boost-stars-go');
      expect(key('spend-dialog'), findsNothing);
      expect(h.game.stars, 100 - 2 * Balance.boostStarCost);
    });
  });
}
