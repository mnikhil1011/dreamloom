import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// One seamless looping track (a lullaby stem or an ambience bed).
/// Abstracted so the mixing logic is tested with a fake.
abstract interface class LoopPlayer {
  /// Sets the source and loop mode; does not start playback.
  Future<void> load(String asset);
  Future<void> play();
  Future<void> pause();
  Future<void> setVolume(double volume);
  Future<Duration?> position();
  Future<void> seek(Duration position);
  Future<void> dispose();
}

typedef LoopPlayerFactory = LoopPlayer Function(String id);

/// The night's music and ambience (docs/audio/README.md):
/// - four lullaby stems that always play in sync, raised layer by layer as
///   the town grows (fades of 5 s; never started late, only made louder);
/// - crickets, wind and chimes under it, plus harbour water while the
///   camera is over Harbour City (2 s fades);
/// - separate Music and Sound switches (ambience counts as sound);
/// - everything paused with the app in the background and resumed
///   together, so the stems stay in step.
///
/// The integrator owns one instance, calls [start] once the game is
/// loaded, sets [musicEnabled] / [soundEnabled] from the saved settings
/// wherever the controller sets `audio.enabled`, calls [setLayers] when a
/// district is built, [setHarbour] from the camera, and forwards app
/// lifecycle changes ([MusicLifecycle] does that).
class MusicService {
  MusicService({
    required LoopPlayerFactory players,
    this.autoTick = true,
    this.tickInterval = const Duration(milliseconds: 100),
  }) : _factory = players;

  final LoopPlayerFactory _factory;

  /// Run fades on a timer. Tests turn it off and call [advance].
  final bool autoTick;
  final Duration tickInterval;

  static const stemAssets = [
    'audio/music/lullaby_1_pad.ogg',
    'audio/music/lullaby_2_musicbox.ogg',
    'audio/music/lullaby_3_harp.ogg',
    'audio/music/lullaby_4_sparkle.ogg',
  ];

  /// Ambience beds and their volumes (README "Suggested volumes").
  static const ambience = {
    'crickets': ('audio/ambience/night_crickets.ogg', 0.5),
    'wind': ('audio/ambience/night_wind.ogg', 0.4),
    'chimes': ('audio/ambience/wind_chimes.ogg', 0.45),
  };
  static const harbourAsset = 'audio/ambience/harbour_water.ogg';
  static const harbourVolume = 0.5;

  /// Each island's own bed, loaded on the first visit, and how loud the
  /// town's beds and the four stems are there: the same lullaby, played
  /// by other hands.
  static const places = {
    'sleepsea': (
      'audio/ambience/deep_sea.ogg',
      0.55,
      {'crickets': 0.0, 'wind': 0.0, 'chimes': 0.0},
      [1.0, 0.45, 0.8, 0.3],
    ),
    'stargarden': (
      'audio/ambience/star_meadow.ogg',
      0.5,
      {'crickets': 0.0, 'wind': 0.3, 'chimes': 1.0},
      [0.7, 1.0, 0.5, 1.4],
    ),
    'dunes': (
      'audio/ambience/desert_wind.ogg',
      0.55,
      {'crickets': 0.0, 'wind': 0.0, 'chimes': 0.0},
      [0.85, 0.25, 1.4, 0.3],
    ),
  };

  /// Every stem plays at this volume once its layer is earned.
  static const stemVolume = 0.55;

  /// A new layer fades in over this long.
  static const layerFade = Duration(seconds: 5);
  static const toggleFade = Duration(seconds: 1);
  static const ambienceFade = Duration(seconds: 2);

  /// The loop length (64 beats at 70 bpm): every stem is exactly this long.
  static const loopLength = Duration(microseconds: 54857143);

  /// Stems more than this far apart get nudged back in step.
  static const resyncTolerance = Duration(milliseconds: 30);

  final _channels = <String, _Channel>{};
  Timer? _timer;
  bool _started = false;
  bool _foreground = true;
  bool _musicOn = true;
  bool _soundOn = true;
  int _layers = 1;
  bool _harbour = false;
  String? _place;
  double _duck = 1;
  double _duckLeft = 0;
  double _sinceResync = 0;
  Future<void> _ops = Future.value();

  bool get started => _started;
  int get layers => _layers;

  /// The Settings sliders, 0 to 1. Ambience follows the sound slider.
  double _musicVolume = 1;
  double _soundVolume = 1;
  double get musicVolume => _musicVolume;
  double get soundVolume => _soundVolume;

  void setVolumes({required double music, required double sound}) {
    final m = music.clamp(0.0, 1.0);
    final s = sound.clamp(0.0, 1.0);
    if (m == _musicVolume && s == _soundVolume) return;
    _musicVolume = m;
    _soundVolume = s;
    _retarget(const Duration(milliseconds: 150));
  }

  bool get musicEnabled => _musicOn;
  bool get soundEnabled => _soundOn;
  bool get inForeground => _foreground;
  bool get harbour => _harbour;

  /// The island the player is on, null in the town.
  String? get place => _place;

  /// Current volume of a channel: `stem0`..`stem3`, `crickets`, `wind`,
  /// `chimes`, `harbour` (tests and the debug readout).
  double volumeOf(String id) => _channels[id]?.volume ?? 0;
  bool isPlaying(String id) => _channels[id]?.playing ?? false;

  /// Queues player calls so they run in order, never in parallel.
  void _op(Future<void> Function() f) {
    _ops = _ops.then((_) => f()).catchError((Object _) {});
  }

  /// Loads every loop, then starts them all at once (locked stems at
  /// volume 0), with the layers already earned at full volume: no fade on
  /// load. Safe to call twice.
  Future<void> start({
    int layers = 1,
    bool harbour = false,
    String? place,
  }) async {
    if (_started) return;
    _started = true;
    _layers = layers.clamp(0, stemAssets.length);
    _harbour = harbour;
    for (var i = 0; i < stemAssets.length; i++) {
      _channels['stem$i'] = _Channel(_factory('stem$i'), stemAssets[i]);
    }
    for (final e in ambience.entries) {
      _channels[e.key] = _Channel(_factory(e.key), e.value.$1);
    }
    _place = places.containsKey(place) ? place : null;
    if (_place case final id?) {
      _channels[id] = _Channel(_factory(id), places[id]!.$1);
    }
    _channels['harbour'] = _Channel(_factory('harbour'), harbourAsset);
    // Set every source first, then start everything in the same turn.
    await Future.wait([
      for (final c in _channels.values) _safe(() => c.player.load(c.asset)),
    ]);
    for (final c in _channels.values) {
      c.target = _targetFor(c);
      c.volume = c.target;
      await _safe(() => c.player.setVolume(c.volume));
    }
    if (_foreground) {
      await Future.wait([
        for (final e in _channels.entries)
          if (_shouldRun(e.key)) _safe(() => _play(e.value)),
      ]);
    }
    _ensureTimer();
  }

  /// Music on or off: fades over 1 s, then pauses the stems (keeping
  /// their position, so they come back in step).
  set musicEnabled(bool on) {
    if (on == _musicOn) return;
    _musicOn = on;
    if (on && _started && _foreground) _resumeStems();
    _retarget(toggleFade);
  }

  /// Sound on or off. Ambience is sound, not music.
  set soundEnabled(bool on) {
    if (on == _soundOn) return;
    _soundOn = on;
    if (on && _started && _foreground) {
      for (final id in [...ambience.keys, 'harbour', ...places.keys]) {
        final c = _channels[id];
        if (c != null && _shouldRun(id) && !c.playing) {
          _op(() => _play(c));
        }
      }
    }
    _retarget(ambienceFade);
  }

  /// The town earned [n] music layers (1..4). New layers fade in over
  /// [layerFade]; the count only goes up within a save.
  void setLayers(int n, {Duration fade = layerFade}) {
    final v = n.clamp(0, stemAssets.length);
    if (v == _layers) return;
    _layers = v;
    _retarget(fade, only: (id) => id.startsWith('stem'));
  }

  /// The camera is over Harbour City: fade the water in (or out).
  void setHarbour(bool over) {
    if (over == _harbour) return;
    _harbour = over;
    final c = _channels['harbour'];
    if (over && c != null && _shouldRun('harbour') && !c.playing) {
      _op(() => _play(c));
    }
    _retarget(ambienceFade, only: (id) => id == 'harbour');
  }

  /// The player went to an island (or home, for null): its own bed fades
  /// in and the lullaby changes hands.
  void setPlace(String? place) {
    final to = places.containsKey(place) ? place : null;
    if (to == _place) return;
    _place = to;
    if (!_started) return;
    if (to != null && !_channels.containsKey(to)) {
      final c = _channels[to] = _Channel(_factory(to), places[to]!.$1);
      _op(() async {
        await _safe(() => c.player.load(c.asset));
        await _safe(() => c.player.setVolume(0));
      });
    }
    for (final id in [...ambience.keys, ...places.keys]) {
      final c = _channels[id];
      if (c != null && _shouldRun(id) && !c.playing) _op(() => _play(c));
    }
    _retarget(ambienceFade);
  }

  /// Dips the music to 60% for [seconds] (under the dawn jingle).
  void duck({double seconds = 2}) {
    _duck = 0.6;
    _duckLeft = seconds;
    _retarget(const Duration(milliseconds: 300));
  }

  /// App lifecycle: pause everything in the background, resume together.
  void setForeground(bool fg) {
    if (fg == _foreground) return;
    _foreground = fg;
    if (!_started) return;
    if (!fg) {
      _timer?.cancel();
      _timer = null;
      for (final c in _channels.values) {
        if (c.playing) _op(() => _pause(c));
      }
    } else {
      // Stems first, together, then the ambience.
      _resumeStems();
      for (final id in [...ambience.keys, 'harbour', ...places.keys]) {
        final c = _channels[id];
        if (c != null && _shouldRun(id) && !c.playing) _op(() => _play(c));
      }
      _ensureTimer();
    }
  }

  void _resumeStems() {
    final stems = [
      for (var i = 0; i < stemAssets.length; i++) _channels['stem$i'],
    ].whereType<_Channel>().where((c) => !c.playing).toList();
    if (stems.isEmpty) return;
    _op(() => Future.wait([for (final c in stems) _play(c)]));
  }

  bool _shouldRun(String id) {
    if (!_foreground) return false;
    if (id.startsWith('stem')) return _musicOn;
    if (id == 'harbour') return _soundOn && _harbour;
    if (places.containsKey(id)) return _soundOn && _place == id;
    return _soundOn && _share(id) > 0;
  }

  /// How much of a town bed is heard where the player is.
  double _share(String id) => places[_place]?.$3[id] ?? 1;

  double _targetFor(_Channel c) {
    final id = _channels.entries.firstWhere((e) => e.value == c).key;
    return _target(id);
  }

  double _target(String id) {
    if (id.startsWith('stem')) {
      final i = int.parse(id.substring(4));
      final hand = places[_place]?.$4[i] ?? 1;
      return _musicOn && i < _layers
          ? stemVolume * hand * _duck * _musicVolume
          : 0;
    }
    if (id == 'harbour') {
      return _soundOn && _harbour ? harbourVolume * _soundVolume : 0;
    }
    if (places[id] case final p?) {
      return _soundOn && _place == id ? p.$2 * _soundVolume : 0;
    }
    return _soundOn ? ambience[id]!.$2 * _share(id) * _soundVolume : 0;
  }

  void _retarget(Duration fade, {bool Function(String id)? only}) {
    for (final e in _channels.entries) {
      if (only != null && !only(e.key)) continue;
      final c = e.value;
      c.target = _target(e.key);
      final dist = (c.target - c.volume).abs();
      final secs = fade.inMicroseconds / 1e6;
      c.rate = secs <= 0 ? double.infinity : math.max(dist / secs, 1e-6);
    }
    _ensureTimer();
  }

  void _ensureTimer() {
    if (!autoTick || !_started || !_foreground || _timer != null) return;
    _timer = Timer.periodic(tickInterval, (_) {
      advance(tickInterval.inMicroseconds / 1e6);
    });
  }

  /// Steps fades by [seconds]; pauses channels that faded to silence;
  /// every ~20 s re-aligns drifting stems.
  void advance(double seconds) {
    if (!_started) return;
    if (_duckLeft > 0) {
      _duckLeft -= seconds;
      if (_duckLeft <= 0) {
        _duck = 1;
        _retarget(const Duration(milliseconds: 800));
      }
    }
    for (final e in _channels.entries) {
      final c = e.value;
      if (c.volume != c.target) {
        final step = c.rate * seconds;
        c.volume = (c.target - c.volume).abs() <= step
            ? c.target
            : c.volume + step * (c.target > c.volume ? 1 : -1);
        final v = c.volume;
        _op(() => c.player.setVolume(v));
      }
      // Silent and not supposed to run: pause to save battery.
      if (c.playing && c.volume == 0 && !_shouldRun(e.key)) {
        _op(() => _pause(c));
      }
    }
    _sinceResync += seconds;
    if (_sinceResync >= 20) {
      _sinceResync = 0;
      _op(resync);
    }
  }

  /// Seeks any stem more than [resyncTolerance] away from stem 1 back in
  /// step. Every stem is the same length, so the same position is the
  /// same musical moment.
  Future<void> resync() async {
    final lead = _channels['stem0'];
    if (lead == null || !lead.playing) return;
    final p0 = await _safeValue(lead.player.position);
    if (p0 == null) return;
    for (var i = 1; i < stemAssets.length; i++) {
      final c = _channels['stem$i'];
      if (c == null || !c.playing) continue;
      final p = await _safeValue(c.player.position);
      if (p == null) continue;
      var diff = (p - p0).inMicroseconds.abs();
      // Positions wrap at the loop end.
      diff = math.min(diff, loopLength.inMicroseconds - diff);
      if (diff > resyncTolerance.inMicroseconds) {
        await _safe(() => c.player.seek(p0));
      }
    }
  }

  /// Waits until queued player calls have run (tests).
  Future<void> flush() => _ops;

  Future<void> _play(_Channel c) async {
    c.playing = true;
    await _safe(c.player.play);
  }

  Future<void> _pause(_Channel c) async {
    c.playing = false;
    await _safe(c.player.pause);
  }

  static Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {
      // Audio must never break the game.
    }
  }

  static Future<T?> _safeValue<T>(Future<T?> Function() f) async {
    try {
      return await f();
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
    await _ops;
    for (final c in _channels.values) {
      await _safe(c.player.dispose);
    }
    _channels.clear();
    _started = false;
  }
}

class _Channel {
  _Channel(this.player, this.asset);
  final LoopPlayer player;
  final String asset;
  double volume = 0;
  double target = 0;
  double rate = double.infinity;
  bool playing = false;
}

/// Which music layer a town has earned (README "Suggested layer
/// thresholds"): 1 from the first night, +1 for the Loomworks, the
/// Market and Stargazing Hill.
int musicLayersFor({
  bool loomworks = false,
  bool market = false,
  bool hill = false,
}) => 1 + (loomworks ? 1 : 0) + (market ? 1 : 0) + (hill ? 1 : 0);

/// A fake player for tests: records calls and keeps a position.
class FakeLoopPlayer implements LoopPlayer {
  FakeLoopPlayer(this.id);
  final String id;
  String? asset;
  bool playing = false;
  bool disposed = false;
  double volume = 1;
  Duration pos = Duration.zero;
  final calls = <String>[];

  @override
  Future<void> load(String asset) async {
    this.asset = asset;
    calls.add('load');
  }

  @override
  Future<void> play() async {
    playing = true;
    calls.add('play');
  }

  @override
  Future<void> pause() async {
    playing = false;
    calls.add('pause');
  }

  @override
  Future<void> setVolume(double v) async {
    volume = v;
  }

  @override
  Future<Duration?> position() async => pos;

  @override
  Future<void> seek(Duration p) async {
    pos = p;
    calls.add('seek');
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

/// Forwards app lifecycle changes to a [MusicService]: background pauses
/// every loop, coming back resumes them together. Brief interruptions
/// (`inactive`: a permission dialog, the notification shade) keep playing.
class MusicLifecycle with WidgetsBindingObserver {
  MusicLifecycle(this.music);
  final MusicService music;

  void attach() => WidgetsBinding.instance.addObserver(this);
  void detach() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        music.setForeground(true);
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        music.setForeground(false);
      case AppLifecycleState.inactive:
        break;
    }
  }
}
