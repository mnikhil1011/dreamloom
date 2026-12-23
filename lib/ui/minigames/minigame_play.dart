import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/minigames.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import 'minigame_session.dart';
import '../../ui/widgets/txt.dart';

/// Where a play is.
enum PlayPhase {
  /// "Ready... go!" before the game moves.
  ready,
  playing,

  /// The app went to the background, or the player tapped pause.
  paused,

  /// Back was pressed: "leave the run?".
  leaving,

  /// Over and paid.
  done,

  /// The engine refused the play (no plays left, cooldown).
  refused,
}

/// What one finished play paid, worked out from the state before and after.
class PlaySummary {
  const PlaySummary({
    required this.tier,
    required this.score,
    required this.partial,
    this.dreamlight = 0,
    this.shards = 0,
    this.stars = 0,
    this.essence = 0,
    this.tamed = 0,
    this.cards = 0,
    this.boostMinutes = 0,
    this.best = 0,
    this.newBest = false,
    this.nookFull = false,
  });

  final MinigameTier tier;
  final double score;

  /// Below bronze: half of bronze was paid.
  final bool partial;
  final double dreamlight;
  final int shards;
  final int stars;
  final double essence;
  final int tamed;
  final int cards;
  final double boostMinutes;
  final double best;
  final bool newBest;

  /// The play earned a tamed nightmare but the Companion Nook was full,
  /// so it became nightmare essence.
  final bool nookFull;

  static PlaySummary of(
    MinigameKind kind,
    GameState before,
    GameState after,
    MinigameResult r,
    double score,
  ) {
    final tier = r.tier ?? MinigameTier.bronze;
    final reward = kind.def.rewards[tier.index];
    final oldBest = before.minigame(kind.id).best;
    return PlaySummary(
      tier: tier,
      score: score,
      partial: belowBronze(kind, score),
      dreamlight: r.dreamlight,
      shards: after.shards - before.shards,
      stars: after.stars - before.stars,
      essence: after.companions.essence - before.companions.essence,
      tamed: math.max(
        0,
        after.companions.nook.length - before.companions.nook.length,
      ),
      cards: reward.cards,
      boostMinutes: reward.boostMinutes,
      best: after.minigame(kind.id).best,
      newBest: score > oldBest && score > 0,
      nookFull:
          r.tier != null &&
          reward.tamed > 0 &&
          after.companions.nook.length - before.companions.nook.length <
              reward.tamed,
    );
  }
}

/// The base of a minigame screen: one play from start to single payout.
///
/// - The play is used when the screen opens (or an unfinished one is
///   resumed), and paid by [MinigameSession.finish], which pays at most
///   once.
/// - Back asks first; leaving pays the score so far.
/// - The score so far is saved every second and when the app goes to the
///   background, which also pauses. If the app is killed, the play stays
///   open in the save and the Minigames sheet offers to finish it: it is
///   paid with the saved score, never replayed (the engine forfeits it
///   after 30 minutes).
/// - Closing the screen any other way pays the score so far.
///
/// One ticker drives the game; the playfield repaints through [frame], so
/// the widget tree does not rebuild per frame.
abstract class MinigameHostState<W extends ConsumerStatefulWidget>
    extends ConsumerState<W>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MinigameKind get kind;

  /// Creates the game (once, when the screen first builds).
  void createGame({required bool reducedMotion});
  void stepGame(double dt);
  bool get gameOver;
  double get gameScore;
  void endGameNow();

  /// The game area (a CustomPaint, usually listening to [frame]).
  Widget buildPlayfield(BuildContext context);

  /// The heads-up display over the playfield.
  Widget buildHud(BuildContext context);

  /// What the leave prompt says.
  String get leaveText;

  late final MinigameSession session;
  late final Ticker _ticker;
  final frame = ValueNotifier<int>(0);
  PlayPhase phase = PlayPhase.ready;
  double countdown = readySeconds;
  bool _created = false;
  bool reducedMotion = false;
  Duration _last = Duration.zero;
  PlaySummary? summary;
  double _sinceCheckpoint = 0;

  static const double readySeconds = 1.4;

  /// Seconds since the screen opened (for idle animations).
  double clock = 0;

  GameController get controller => ref.read(gameProvider.notifier);

  @override
  void initState() {
    super.initState();
    session = MinigameSession(controller, kind);
    // The play is used once this first frame is built (providers can't
    // change while widgets build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ok = session.begin();
      if (ok && session.resumed) {
        // Left open when the app was killed: finish it with the score it
        // had, rather than playing the spent play again.
        _complete(session.resumedScore);
        return;
      }
      // Rebuild either way: back now asks before leaving.
      setState(() {
        if (!ok) phase = PlayPhase.refused;
      });
    });
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_created) {
      _created = true;
      reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      createGame(reducedMotion: reducedMotion);
    }
  }

  void _onTick(Duration elapsed) {
    final dt = math.min(0.1, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    if (dt <= 0) return;
    advance(dt);
  }

  /// One frame of [dt] seconds (the ticker calls this; tests may too).
  void advance(double dt) {
    clock += dt;
    switch (phase) {
      case PlayPhase.ready:
        if (!session.begun) break;
        countdown -= dt;
        if (countdown <= 0) setState(() => phase = PlayPhase.playing);
      case PlayPhase.playing:
        stepGame(dt);
        if (gameOver) {
          _complete(gameScore);
        } else {
          _sinceCheckpoint += dt;
          if (_sinceCheckpoint >= 1) {
            _sinceCheckpoint = 0;
            session.checkpoint(gameScore);
          }
        }
      case PlayPhase.done:
        // Let the last sparks fade.
        stepGame(dt);
      case PlayPhase.paused:
      case PlayPhase.leaving:
      case PlayPhase.refused:
        break;
    }
    frame.value++;
  }

  /// Pays the play (once) with [score] and shows the result.
  void _complete(double score) {
    if (phase == PlayPhase.done) return;
    final before = controller.game;
    final r = session.finish(score);
    final after = controller.game;
    setState(() {
      phase = PlayPhase.done;
      summary = r == null || r.tier == null
          ? null
          : PlaySummary.of(kind, before, after, r, score);
    });
  }

  /// Ends the game now and pays the score so far.
  void finishNow() {
    if (phase == PlayPhase.done || phase == PlayPhase.refused) return;
    endGameNow();
    _complete(gameScore);
  }

  void pause() {
    if (phase == PlayPhase.ready || phase == PlayPhase.playing) {
      setState(() => phase = PlayPhase.paused);
    }
  }

  void resume() {
    if (phase == PlayPhase.paused || phase == PlayPhase.leaving) {
      setState(() {
        phase = PlayPhase.ready;
        countdown = readySeconds * 0.7;
      });
    }
  }

  /// Back while playing: pause and ask.
  void askToLeave() {
    if (phase == PlayPhase.ready ||
        phase == PlayPhase.playing ||
        phase == PlayPhase.paused) {
      setState(() => phase = PlayPhase.leaving);
    }
  }

  /// Leaves the play: pays the score so far and shows what it earned
  /// (the result's button then closes the screen).
  void leave() => finishNow();

  bool get canPop =>
      phase == PlayPhase.done || phase == PlayPhase.refused || !session.begun;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      // Saved now: the app may be killed while it is away.
      if (phase != PlayPhase.done) session.checkpoint(gameScore, persist: true);
      pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    frame.dispose();
    // Closed without finishing (e.g. the route was removed): the score so
    // far is paid, after the tree settles (providers can't change while
    // widgets are being disposed). finish() pays at most once.
    if (session.begun && !session.finished) {
      final score = gameScore;
      final s = session;
      scheduleMicrotask(() {
        try {
          s.finish(score);
        } on Object catch (_) {
          // The app's provider container outlives every screen; it is
          // only gone when the whole app is (or a test tore it down), and
          // then there is nothing left to pay into.
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) askToLeave();
      },
      child: Scaffold(
        backgroundColor: Palette.skyTop,
        body: Stack(
          fit: StackFit.expand,
          children: [
            buildPlayfield(context),
            SafeArea(child: buildHud(context)),
            if (phase == PlayPhase.ready && session.begun)
              _ReadyBanner(
                key: const Key('mg-ready'),
                text: countdown > readySeconds * 0.35 ? 'Ready...' : 'Go!',
              ),
            if (phase == PlayPhase.paused)
              _Panel(
                key: const Key('mg-paused'),
                title: 'Paused',
                body: 'Take your time. The nightmares wait for you.',
                primary: ('Resume', resume),
                secondary: ('End now', finishNow),
              ),
            if (phase == PlayPhase.leaving)
              _Panel(
                key: const Key('mg-leaving'),
                title: 'Leave now?',
                body: leaveText,
                primary: ('Keep playing', resume),
                secondary: ('Leave', leave),
              ),
            if (phase == PlayPhase.refused) _refusedPanel(context),
            if (phase == PlayPhase.done) _resultPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _refusedPanel(BuildContext context) {
    final g = controller.game;
    final ready = MinigameRules.readyAt(g, kind.id, controller.now);
    final wait = ready == null
        ? ''
        : tr(' Next play in {0}.', [
            formatDuration(ready.difference(controller.now)),
          ]);
    return _Panel(
      key: const Key('mg-refused'),
      title: 'Not just yet',
      body: tr('{0} needs a rest.{1}', [kind.def.name, wait]),
      primary: ('Close', () => Navigator.of(context).maybePop()),
    );
  }

  Widget _resultPanel(BuildContext context) {
    final s = summary;
    if (s == null) {
      return _Panel(
        key: const Key('mg-result'),
        title: 'The night moved on',
        body: 'That play ran out of time, so nothing was paid.',
        primary: ('Close', () => Navigator.of(context).maybePop()),
      );
    }
    return ResultPanel(
      key: const Key('mg-result'),
      kind: kind,
      summary: s,
      onDone: () => Navigator.of(context).maybePop(),
    );
  }
}

class _ReadyBanner extends StatelessWidget {
  const _ReadyBanner({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: Txt(
        text,
        style: baloo(46, weight: 800, color: Palette.windowGlow).copyWith(
          shadows: const [Shadow(color: Color(0xCC14123A), blurRadius: 16)],
        ),
      ),
    ),
  );
}

/// A centred card over a dimmed game.
class _Panel extends StatelessWidget {
  const _Panel({
    super.key,
    required this.title,
    required this.body,
    required this.primary,
    this.secondary,
  });

  final String title;
  final String body;
  final (String, VoidCallback) primary;
  final (String, VoidCallback)? secondary;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x9914123A),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlowCard(
          glow: Palette.aurora[1],
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Txt(
                title,
                textAlign: TextAlign.center,
                style: baloo(24, weight: 800),
              ),
              const SizedBox(height: 8),
              Txt(
                body,
                textAlign: TextAlign.center,
                style: baloo(15, color: Palette.textDim),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (secondary != null)
                    OutlinedButton(
                      key: Key('mg-${secondary!.$1.toLowerCase()}'),
                      onPressed: secondary!.$2,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Palette.text,
                        minimumSize: const Size(48, 44),
                        side: const BorderSide(color: Palette.textDim),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Txt(secondary!.$1),
                    ),
                  FilledButton(
                    key: Key('mg-${primary.$1.toLowerCase()}'),
                    onPressed: primary.$2,
                    child: Txt(primary.$1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Medal colours.
Color tierColor(MinigameTier t) => switch (t) {
  MinigameTier.bronze => const Color(0xFFE0A070),
  MinigameTier.silver => const Color(0xFFD8E2F0),
  MinigameTier.gold => Palette.moonGold,
};

String tierName(MinigameTier t) => switch (t) {
  MinigameTier.bronze => 'Bronze',
  MinigameTier.silver => 'Silver',
  MinigameTier.gold => 'Gold',
};

/// A round medal with a star.
class TierMedal extends StatelessWidget {
  const TierMedal({super.key, required this.tier, this.size = 72});
  final MinigameTier tier;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('{0} medal', [tierName(tier)]),
    child: CustomPaint(
      size: Size.square(size),
      painter: _MedalPainter(tierColor(tier)),
    ),
  );
}

class _MedalPainter extends CustomPainter {
  _MedalPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    if (size.shortestSide > 30) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawCircle(
      c,
      r * 0.86,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Color.lerp(color, Colors.white, 0.55)!, color],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r * 0.7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = Colors.white.withValues(alpha: 0.6),
    );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r * 0.46 : r * 0.2;
      final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFF2B2560));
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.color != color;
}

/// The end of a play: medal, score, what it paid.
class ResultPanel extends StatelessWidget {
  const ResultPanel({
    super.key,
    required this.kind,
    required this.summary,
    required this.onDone,
  });

  final MinigameKind kind;
  final PlaySummary summary;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final t = kind.def.thresholds;
    final next = switch (s.tier) {
      MinigameTier.bronze when s.partial => tr(
        'Bronze at {0}: half of bronze paid this time.',
        [t[0].round()],
      ),
      MinigameTier.bronze => tr('Silver at {0}.', [t[1].round()]),
      MinigameTier.silver => tr('Gold at {0}.', [t[2].round()]),
      MinigameTier.gold => 'The best a dreamer can do!',
    };
    final rewards = <(String, String)>[
      if (s.dreamlight > 0) ('dreamlight', formatNumber(s.dreamlight)),
      if (s.shards > 0) ('shard', '${s.shards}'),
      if (s.stars > 0) ('star', '${s.stars}'),
      if (s.essence > 0) ('essence', tr('{0} essence', [s.essence.round()])),
      if (s.tamed > 0) ('tamed', tr('{0} tamed nightmare', [s.tamed])),
      if (s.cards > 0) ('card', tr('{0} rare card', [s.cards])),
      if (s.boostMinutes > 0)
        ('boost', tr('{0} min boost', [s.boostMinutes.round()])),
    ];
    return ColoredBox(
      color: const Color(0xAA14123A),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlowCard(
            glow: tierColor(s.tier),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TierMedal(tier: s.tier, size: 84),
                const SizedBox(height: 6),
                Txt(
                  s.partial ? 'Nearly bronze' : tr('{0}!', [tierName(s.tier)]),
                  key: const Key('mg-tier'),
                  style: baloo(28, weight: 800, color: tierColor(s.tier)),
                ),
                Semantics(
                  liveRegion: true,
                  child: Txt(
                    tr('Score {0}{1}', [
                      s.score.round(),
                      s.newBest ? '  ·  new best!' : '',
                    ]),
                    key: const Key('mg-score'),
                    style: baloo(18, weight: 700),
                  ),
                ),
                Txt(next, style: baloo(14, color: Palette.textDim)),
                if (s.nookFull)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Txt(
                      'The Companion Nook is full, so this tamed nightmare '
                      'became nightmare essence. Wake the ones that are ready '
                      'to make room.',
                      key: const Key('mg-nook-full'),
                      textAlign: TextAlign.center,
                      style: baloo(14, color: Palette.moonGold),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final r in rewards) _RewardChip(r.$1, r.$2)],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('mg-collect'),
                  onPressed: onDone,
                  child: const Txt('Lovely!'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip(this.kind, this.text);
  final String kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final Widget icon = switch (kind) {
      'shard' => const GameIcon('cur_shard', size: 18),
      'star' => const GameIcon('cur_star', size: 18),
      'dreamlight' => const GameIcon('cur_dreamlight', size: 18),
      'essence' => const Icon(
        Icons.blur_on_rounded,
        size: 18,
        color: Color(0xFFB9A8FF),
      ),
      'tamed' => const Icon(Icons.egg_rounded, size: 18, color: Palette.text),
      'card' => const Icon(Icons.style_rounded, size: 18, color: Palette.text),
      _ => const Icon(Icons.bolt_rounded, size: 18, color: Palette.moonGold),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Palette.cardHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 5),
          Txt(text, style: baloo(14, weight: 700)),
        ],
      ),
    );
  }
}

/// Hearts as a row of icons.
class HeartsRow extends StatelessWidget {
  const HeartsRow({super.key, required this.hearts, this.max = 3});
  final int hearts;
  final int max;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('{0} of {1} hearts', [hearts, max]),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: AnimatedScale(
              scale: i < hearts ? 1 : 0.8,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                i < hearts
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 26,
                color: i < hearts ? const Color(0xFFFF8FB1) : Palette.textDim,
              ),
            ),
          ),
      ],
    ),
  );
}

/// A small round icon button on the HUD (pause, close).
class HudButton extends StatelessWidget {
  const HudButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: trn(label),
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: const Color(0x66221E52),
      minimumSize: const Size(48, 48),
    ),
    icon: Icon(icon, color: Palette.text),
  );
}
