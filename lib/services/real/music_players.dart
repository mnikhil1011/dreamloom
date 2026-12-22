import 'package:audioplayers/audioplayers.dart';

import '../music_service.dart';

/// A [LoopPlayer] on audioplayers: a looping Android MediaPlayer that
/// never reports its position on its own (the music service asks now and
/// then to keep the stems in step). It uses the global audio context
/// [GameAudio] sets (mix with others, respect silent mode), so the music
/// never interrupts the player's own audio.
class AudioplayersLoopPlayer implements LoopPlayer {
  AudioplayersLoopPlayer(String id)
    : _p = AudioPlayer(playerId: 'loop_$id')..positionUpdater = null;

  final AudioPlayer _p;

  /// The factory to hand to [MusicService].
  static LoopPlayer create(String id) => AudioplayersLoopPlayer(id);

  @override
  Future<void> load(String asset) async {
    await _p.setReleaseMode(ReleaseMode.loop);
    await _p.setPlayerMode(PlayerMode.mediaPlayer);
    await _p.setSource(AssetSource(asset));
  }

  @override
  Future<void> play() => _p.resume();

  @override
  Future<void> pause() => _p.pause();

  @override
  Future<void> setVolume(double volume) => _p.setVolume(volume);

  @override
  Future<Duration?> position() => _p.getCurrentPosition();

  @override
  Future<void> seek(Duration position) => _p.seek(position);

  @override
  Future<void> dispose() => _p.dispose();
}
