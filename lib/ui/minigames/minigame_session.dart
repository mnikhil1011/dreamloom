import '../../app/game_controller.dart';
import '../../config/minigames.dart';
import '../../game/engine/engine.dart';

/// The minigames the UI can play, by their engine id.
enum MinigameKind {
  nightmareRun('nightmare_run'),
  bottle('bottle'),
  nightFlight('night_flight'),
  conveyorSort('conveyor_sort'),
  constellation('constellation'),
  haggle('haggle');

  const MinigameKind(this.id);
  final String id;

  MinigameDef get def => Minigames.byId[id]!;

  /// Whether there is a game to play in this release.
  bool get playable => this == nightmareRun || this == bottle;

  static MinigameKind? byId(String id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

/// The tier a score earns, as the engine pays it.
MinigameTier tierForScore(MinigameKind kind, double score) =>
    MinigameRules.tierFor(kind.def, score);

/// Whether a score is below bronze (the engine pays half of bronze).
bool belowBronze(MinigameKind kind, double score) =>
    score < kind.def.thresholds[0];

/// One play of a minigame, from start (or resume) to the single payout.
///
/// [begin] uses a play through the controller, or picks up a play that is
/// already in progress (the app was killed mid-game: the play was spent
/// and saved with its running score, so it is finished with that score,
/// never replayed: [resumedScore]). [finish] pays
/// through `finishMinigame` at most once, however often it is called: a
/// double tap, the back button and the screen closing all go through it.
class MinigameSession {
  MinigameSession(this.controller, this.kind);

  final GameController controller;
  final MinigameKind kind;

  bool _begun = false;
  bool _finished = false;
  bool _resumed = false;
  MinigameResult? _result;

  bool get begun => _begun;
  bool get finished => _finished;

  /// The play was already in progress when this session began.
  bool get resumed => _resumed;

  /// The score saved for the play that was resumed.
  double get resumedScore => controller.game.minigame(kind.id).runScore;

  /// Saves the score so far (see `GameController.checkpointMinigame`).
  void checkpoint(double score, {bool persist = false}) {
    if (!_begun || _finished || _resumed) return;
    controller.checkpointMinigame(kind.id, score, persist: persist);
  }

  MinigameResult? get result => _result;

  /// Whether a play of [kind] is waiting to be finished (spent, not paid).
  static bool hasOpenPlay(GameController c, MinigameKind kind) =>
      MinigameRules.inProgress(c.game, kind.id, c.now);

  /// Starts (or resumes) the play. False when the engine refused (no
  /// plays left, a cooldown, not built).
  bool begin() {
    if (_begun) return true;
    if (hasOpenPlay(controller, kind)) {
      _resumed = true;
      _begun = true;
      return true;
    }
    _begun = controller.startMinigame(kind.id);
    return _begun;
  }

  /// Ends the play with [score] and pays its tier, once. Later calls
  /// return the first result. Null when nothing was paid (the play had
  /// timed out, or never began).
  MinigameResult? finish(double score) {
    if (!_begun || _finished) return _result;
    _finished = true;
    _result = controller.finishMinigame(kind.id, score);
    return _result;
  }
}
