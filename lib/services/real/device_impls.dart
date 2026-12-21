import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';

import '../audio_service.dart';
import '../device_services.dart';

/// Sound effects with audioplayers. Effects use the "ambient" audio
/// context so they follow the phone's silent mode and never interrupt
/// other apps' audio.
class GameAudio implements AudioService {
  GameAudio() {
    AudioPlayer.global.setAudioContext(
      AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: true,
      ).build(),
    );
  }

  final Map<Sfx, AudioPlayer> _players = {};

  @override
  bool enabled = true;

  @override
  Future<void> play(Sfx sfx) async {
    if (!enabled) return;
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
      await player.play(AssetSource('audio/${sfx.name}.ogg'), volume: 0.6);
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
}
