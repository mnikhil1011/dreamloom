import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';

import '../audio_service.dart';
import '../device_services.dart';

/// Sound effects with audioplayers. Effects use the "ambient" audio
/// context so they follow the phone's silent mode and never interrupt
/// other apps' audio.
class GameAudio implements AudioService {
  GameAudio() {
    // A game's own sound: it follows the media volume, so it plays with the
    // ringer off and is silent at media volume zero. No focus asked: a
    // podcast keeps playing.
    AudioPlayer.global.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ),
    );
  }

  final Map<Sfx, AudioPlayer> _players = {};

  @override
  bool enabled = true;

  @override
  double volume = 1;

  @override
  Future<void> play(Sfx sfx, {double pitch = 1}) async {
    if (!enabled || volume <= 0) return;
    try {
      final player = _players.putIfAbsent(
        sfx,
        () => AudioPlayer()
          // Short effects never read their position. The default updater
          // asks for a callback on every frame while a sound plays, which
          // wastes battery.
          ..positionUpdater = null
          ..setPlayerMode(PlayerMode.lowLatency),
      );
      await player.stop();
      await player.play(AssetSource('audio/${sfx.file}'), volume: 0.6 * volume);
      // Set every time: the player keeps its last rate.
      await player.setPlaybackRate(pitch);
    } catch (_) {
      // A missing sound must never break the game.
    }
  }
}

class SystemShare implements ShareService {
  const SystemShare();

  @override
  Future<bool> share(String text) async {
    final r = await SharePlus.instance.share(ShareParams(text: text));
    return r.status != ShareResultStatus.unavailable;
  }

  @override
  Future<bool> sharePicture(Uint8List png, String text) async {
    final r = await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: const ['dreamloom.png'],
      ),
    );
    return r.status != ShareResultStatus.unavailable;
  }
}
