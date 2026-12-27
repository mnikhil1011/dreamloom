/// Short sound effects (SPEC.md asset list, plus the 1.3 station sounds
/// in docs/audio/README.md). [file] is relative to `assets/audio/`.
enum Sfx {
  tap('tap.ogg'),
  collect('collect.ogg'),
  buy('buy.ogg'),
  milestone('milestone.ogg'),
  helper('helper.ogg'),
  dawn('dawn.ogg'),
  purchase('purchase.ogg'),

  /// Moon Well: a bucket "bloop" with droplets.
  wellSplash('sfx/well_splash.ogg'),

  /// Dream Post: a paper whoosh and a bell ting.
  postSend('sfx/post_send.ogg'),

  /// Loomworks machines and conveyors.
  machineClunk('sfx/machine_clunk.ogg'),

  /// Sleepwalk Boulevard parade.
  paradeChime('sfx/parade_chime.ogg'),

  /// A mystery plot's mist clearing.
  mistPuff('sfx/mist_puff.ogg'),

  /// Stargazing Hill telescope.
  telescopeTing('sfx/telescope_ting.ogg'),

  /// The Sleepsea: the Bell's ping, and bubbles as it goes down.
  sonarPing('sfx/sonar_ping.ogg'),
  bubbles('sfx/bubbles.ogg'),

  /// The Stargarden: a ripe star comes off its stem, and Ondo sings.
  starPluck('sfx/star_pluck.ogg'),
  whaleSong('sfx/whale_song.ogg'),

  /// The Hourglass Dunes: a caravan's bells, and the Great Hourglass
  /// turning over.
  caravanBells('sfx/caravan_bells.ogg'),
  sandFlip('sfx/sand_flip.ogg'),

  /// A reward taken, a chest, a lantern lit, a sheet opened, and a
  /// keeper's skill (1.6 launch): these had borrowed other sounds.
  claim('sfx/claim.ogg'),
  chestOpen('sfx/chest_open.ogg'),
  lantern('sfx/lantern.ogg'),
  page('sfx/page.ogg'),
  skill('sfx/skill.ogg'),

  /// Someone at the door with a request (1.9).
  knock('sfx/knock.ogg');

  const Sfx(this.file);
  final String file;
}

abstract interface class AudioService {
  /// [pitch] above 1 plays faster and higher (quick taps climb).
  Future<void> play(Sfx sfx, {double pitch = 1});

  /// Turned on or off from Settings; also respects the phone's silent mode
  /// because effects play on the notification-independent media stream
  /// only when [enabled].
  set enabled(bool value);
  bool get enabled;

  /// The Settings slider, 0 to 1 (1.5).
  set volume(double value);
  double get volume;
}

class FakeAudio implements AudioService {
  final played = <Sfx>[];
  final pitches = <double>[];

  @override
  bool enabled = true;

  @override
  double volume = 1;

  @override
  Future<void> play(Sfx sfx, {double pitch = 1}) async {
    if (!enabled) return;
    played.add(sfx);
    pitches.add(pitch);
  }
}
