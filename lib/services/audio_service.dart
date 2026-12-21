/// Short sound effects (SPEC.md asset list).
enum Sfx { tap, collect, buy, milestone, helper, dawn, purchase }

abstract interface class AudioService {
  Future<void> play(Sfx sfx);

  /// Turned on or off from Settings; also respects the phone's silent mode
  /// because effects play on the notification-independent media stream
  /// only when [enabled].
  set enabled(bool value);
  bool get enabled;
}

class FakeAudio implements AudioService {
  final played = <Sfx>[];

  @override
  bool enabled = true;

  @override
  Future<void> play(Sfx sfx) async {
    if (enabled) played.add(sfx);
  }
}
