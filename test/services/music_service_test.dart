import 'dart:io';

import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/music_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, FakeLoopPlayer> players;
  late MusicService music;

  setUp(() {
    players = {};
    music = MusicService(
      players: (id) => players[id] = FakeLoopPlayer(id),
      autoTick: false,
    );
  });

  Future<void> run(double seconds) async {
    for (var t = 0.0; t < seconds - 1e-9; t += 0.1) {
      music.advance(0.1);
    }
    await music.flush();
  }

  test('every audio asset it plays exists', () {
    for (final a in [
      ...MusicService.stemAssets,
      for (final e in MusicService.ambience.values) e.$1,
      MusicService.harbourAsset,
      for (final s in Sfx.values) 'audio/${s.file}',
    ]) {
      expect(File('assets/$a').existsSync(), isTrue, reason: a);
    }
  });

  test('starts every stem together, locked layers silent', () async {
    await music.start(layers: 2);
    await music.flush();
    for (var i = 0; i < 4; i++) {
      final p = players['stem$i']!;
      expect(p.asset, MusicService.stemAssets[i]);
      expect(p.playing, isTrue, reason: 'never start a stem late');
      expect(p.calls.indexOf('load'), lessThan(p.calls.indexOf('play')));
    }
    expect(players['stem0']!.volume, MusicService.stemVolume);
    expect(players['stem1']!.volume, MusicService.stemVolume);
    expect(players['stem2']!.volume, 0);
    expect(players['stem3']!.volume, 0);
    // Ambience on, harbour water off (not in Harbour City).
    expect(players['crickets']!.volume, 0.5);
    expect(players['wind']!.volume, 0.4);
    expect(players['chimes']!.volume, 0.45);
    expect(players['harbour']!.playing, isFalse);
  });

  test('a new layer fades in over about five seconds', () async {
    await music.start(layers: 1);
    music.setLayers(2);
    await run(1);
    final early = music.volumeOf('stem1');
    expect(early, greaterThan(0));
    expect(early, lessThan(MusicService.stemVolume * 0.3));
    await run(3);
    expect(music.volumeOf('stem1'), lessThan(MusicService.stemVolume));
    await run(1.1);
    expect(music.volumeOf('stem1'), MusicService.stemVolume);
    expect(players['stem1']!.volume, MusicService.stemVolume);
    // Other layers did not move.
    expect(music.volumeOf('stem0'), MusicService.stemVolume);
    expect(music.volumeOf('stem2'), 0);
  });

  test(
    'music off fades the stems and pauses them; on resumes in step',
    () async {
      await music.start(layers: 3);
      music.musicEnabled = false;
      await run(0.5);
      expect(music.volumeOf('stem0'), greaterThan(0));
      await run(0.7);
      for (var i = 0; i < 4; i++) {
        expect(music.volumeOf('stem$i'), 0);
        expect(players['stem$i']!.playing, isFalse);
      }
      // Ambience is sound, not music.
      expect(players['crickets']!.playing, isTrue);
      music.musicEnabled = true;
      await music.flush();
      for (var i = 0; i < 4; i++) {
        expect(players['stem$i']!.playing, isTrue);
      }
      await run(1.1);
      expect(music.volumeOf('stem2'), MusicService.stemVolume);
      expect(music.volumeOf('stem3'), 0);
    },
  );

  test('sound off fades the ambience but not the music', () async {
    await music.start(layers: 1);
    music.soundEnabled = false;
    await run(2.1);
    expect(music.volumeOf('crickets'), 0);
    expect(players['crickets']!.playing, isFalse);
    expect(players['stem0']!.playing, isTrue);
    music.soundEnabled = true;
    await run(2.1);
    expect(players['wind']!.playing, isTrue);
    expect(music.volumeOf('wind'), 0.4);
  });

  test('an island brings its own bed and changes the lullaby', () async {
    await music.start(layers: 4);
    music.setPlace('dunes');
    music.advance(2);
    await music.flush();
    expect(music.volumeOf('dunes'), MusicService.places['dunes']!.$2);
    expect(music.isPlaying('dunes'), isTrue);
    expect(music.volumeOf('crickets'), 0);
    expect(music.isPlaying('crickets'), isFalse, reason: 'silent: paused');
    expect(music.volumeOf('stem1'), lessThan(MusicService.stemVolume));

    music.setPlace('sleepsea');
    music.advance(2);
    await music.flush();
    expect(music.isPlaying('dunes'), isFalse);
    expect(music.isPlaying('sleepsea'), isTrue);

    music.setPlace(null);
    music.advance(2);
    await music.flush();
    expect(music.isPlaying('sleepsea'), isFalse);
    expect(music.volumeOf('crickets'), 0.5);
    expect(music.volumeOf('stem1'), MusicService.stemVolume);
  });

  test('every island bed is a real file', () {
    for (final p in MusicService.places.values) {
      expect(File('assets/${p.$1}').existsSync(), isTrue, reason: p.$1);
    }
  });

  test('harbour water fades in over Harbour City and out again', () async {
    await music.start();
    music.setHarbour(true);
    await music.flush();
    expect(players['harbour']!.playing, isTrue);
    await run(1);
    expect(music.volumeOf('harbour'), closeTo(0.25, 0.02));
    await run(1.1);
    expect(music.volumeOf('harbour'), MusicService.harbourVolume);
    music.setHarbour(false);
    await run(2.1);
    expect(music.volumeOf('harbour'), 0);
    expect(players['harbour']!.playing, isFalse);
  });

  test('background pauses everything; foreground resumes together', () async {
    await music.start(layers: 2);
    music.setForeground(false);
    await music.flush();
    for (final p in players.values) {
      expect(p.playing, isFalse, reason: p.id);
    }
    // Layer changes while away are kept but nothing plays.
    music.setLayers(3);
    await run(6);
    expect(players['stem2']!.playing, isFalse);
    music.setForeground(true);
    await music.flush();
    for (var i = 0; i < 4; i++) {
      expect(players['stem$i']!.playing, isTrue);
    }
    expect(players['harbour']!.playing, isFalse);
    expect(players['crickets']!.playing, isTrue);
  });

  test('lifecycle observer pauses on paused, not on inactive', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await music.start();
    final life = MusicLifecycle(music);
    life.didChangeAppLifecycleState(AppLifecycleState.inactive);
    expect(music.inForeground, isTrue);
    life.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(music.inForeground, isFalse);
    life.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(music.inForeground, isTrue);
  });

  test('drifting stems are seeked back in step', () async {
    await music.start(layers: 4);
    players['stem0']!.pos = const Duration(seconds: 10);
    players['stem1']!.pos = const Duration(seconds: 10, milliseconds: 10);
    players['stem2']!.pos = const Duration(seconds: 10, milliseconds: 80);
    // Across the loop seam: 54.85 s is 10 ms before 0.
    players['stem0']!.pos = Duration.zero;
    players['stem3']!.pos =
        MusicService.loopLength - const Duration(milliseconds: 10);
    players['stem1']!.pos = const Duration(milliseconds: 10);
    await music.resync();
    expect(players['stem1']!.calls, isNot(contains('seek')));
    expect(players['stem2']!.calls, contains('seek'));
    expect(players['stem2']!.pos, Duration.zero);
    expect(players['stem3']!.calls, isNot(contains('seek')));
  });

  test('ducking dips the music briefly', () async {
    await music.start(layers: 1);
    music.duck(seconds: 1);
    await run(0.4);
    expect(
      music.volumeOf('stem0'),
      closeTo(MusicService.stemVolume * 0.6, 1e-9),
    );
    await run(2);
    expect(music.volumeOf('stem0'), MusicService.stemVolume);
  });

  test('layers follow the districts', () {
    expect(musicLayersFor(), 1);
    expect(musicLayersFor(loomworks: true), 2);
    expect(musicLayersFor(loomworks: true, market: true, hill: true), 4);
  });

  test('a failing player never throws', () async {
    final m = MusicService(players: (_) => _Broken(), autoTick: false);
    await m.start(layers: 2);
    m.setLayers(3);
    m.advance(1);
    await m.flush();
    await m.resync();
    await m.dispose();
  });
}

class _Broken implements LoopPlayer {
  @override
  Future<void> load(String asset) => Future.error('no');
  @override
  Future<void> play() => Future.error('no');
  @override
  Future<void> pause() => Future.error('no');
  @override
  Future<void> setVolume(double v) => Future.error('no');
  @override
  Future<Duration?> position() => Future.error('no');
  @override
  Future<void> seek(Duration p) => Future.error('no');
  @override
  Future<void> dispose() => Future.error('no');
}
