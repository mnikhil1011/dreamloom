import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../guide/guide_overlay.dart';
import '../guide/intro_story.dart';
import '../guide/lesson_player.dart';
import '../guide/luma_lessons.dart';
import '../islands/island_art.dart';
import '../world/crew.dart';
import '../world/world_camera.dart';
import '../world/world_scene.dart';
import 'ask_luma.dart';
import '../screens/settings_sheet.dart';
import '../widgets/banners.dart';
import '../widgets/common.dart';
import 'chip_dismissals.dart';
import 'home_controller.dart';
import 'station_cards.dart';
import 'town_map.dart';
import 'world_home.dart';
import '../../ui/widgets/txt.dart';

/// Luma over the whole home: the opening story (once), the five guided
/// first steps (a finger and a circle on the thing to tap, the rest
/// dimmed), then a short lesson whenever something new comes up, and
/// replays from "Ask Luma".
class LumaGuide extends ConsumerStatefulWidget {
  const LumaGuide({super.key, required this.home, required this.child});

  final HomeController home;
  final Widget child;

  @override
  ConsumerState<LumaGuide> createState() => LumaGuideState();
}

class LumaGuideState extends ConsumerState<LumaGuide> {
  /// Another tab or an island: nothing of the town to point at.
  static bool _away(AppModel m) =>
      m.tab != HomeTabs.town || m.game?.islands.place != null;

  static const _none = <GuideStep>[];

  /// What is playing: `tut-N`, `tut-N-wait`, `tut-N-again-K`, `lesson-ID`,
  /// `replay-ID`, or empty for nothing.
  String _tag = '';
  List<GuideStep> _steps = _none;
  int _again = 0;
  DateTime _lastLessonEnd = DateTime.fromMillisecondsSinceEpoch(0);
  bool _finishing = false;

  /// Time to play between two lessons.
  static const lessonGap = Duration(seconds: 45);

  /// So long a lesson waits for the mission at most: with plenty of light
  /// there is always one within reach, and a new place wants its word.
  static const lessonHold = Duration(minutes: 1);
  DateTime? _heldSince;

  HomeController get home => widget.home;
  GameController get _c => ref.read(gameProvider.notifier);
  GameState get _g => ref.read(gameProvider).game!;

  /// What Luma is showing now (tests).
  String get playing => _tag;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  bool get _introDue => introDueIn(_g);

  /// The story waits until the player has drawn moonlight and their first
  /// loom glowed (1.9): hands first, then the tale it belongs to.
  static bool introDueIn(GameState g) =>
      !g.hintsSeen.contains(GameController.introHint) &&
      g.tutorialStep < GameState.tutorialDone &&
      (g.tutorialStep > 2 || g.tutorialStep == 2 && g.porch > 0);

  // ----------------------------------------------------------- choosing

  void _update() {
    if (!mounted) return;
    final m = ref.read(gameProvider);
    final g = m.game;
    if (g == null) return;
    if (_introDue) return _play('', _none);
    final replay = ref.read(lumaReplayProvider);
    if (replay != null) {
      ref.read(lumaReplayProvider.notifier).clear();
      return _startLesson(replay, replay: true);
    }
    // Welcome back comes first (QA round 7: the Moon Tree lesson covered
    // its card after a Dawn): a lesson waits, unseen, until it is
    // collected, then starts again.
    if (m.welcomeBack != null && _tag.startsWith('lesson-')) {
      return _play('', _none);
    }
    if (_tag.startsWith('replay-') || _tag.startsWith('lesson-')) return;
    if (g.tutorialStep < GameState.tutorialDone) {
      if (_away(m)) return _play('', _none);
      final step = g.tutorialStep;
      // Her first words wait for the town: the finger used to point at the
      // well through "Luma is lighting the lamps" (QA on 1.7.1 and 1.8).
      if (_tag.isEmpty && (home.worldHomeKey.currentState?.arriving ?? false)) {
        return;
      }
      if (!_tag.startsWith('tut-$step')) {
        _again = 0;
        _play(_tutTag(g, step), _tutorialSteps(g, step, again: false));
      } else if (_tag.endsWith('-wait') && canDo(g, step)) {
        _play(_tutTag(g, step), _tutorialSteps(g, step, again: false));
      }
      return;
    }
    if (_tag.startsWith('tut-')) _play('', _none);
    if (!_finishing && g.tutorialStep >= GameState.tutorialDone) {
      // Only once per save: the engine moved past the last step (and the
      // first lessons count as heard: look again next frame).
      if (!g.seenLessons.contains('upgrades')) {
        _finishing = true;
        _c.finishTutorial(skipped: false);
        // What just appeared, in one line.
        ref
            .read(newsProvider.notifier)
            .say(News('town-open', tr('The Shop and your Journal are open!')));
        WidgetsBinding.instance.addPostFrameCallback((_) => _update());
        return;
      }
    }
    if (_away(m) || m.welcomeBack != null) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    // One at a time, and never between the player and what they can do
    // now: a reward to take or the mission within reach comes first (1.8).
    if (_c.now.difference(_lastLessonEnd) < lessonGap) return;
    final due = Engine.lessonDue(g, _c.now);
    if (due == null) {
      _heldSince = null;
      return;
    }
    final busy =
        (GoalRules.current(g)?.done ?? false) ||
        GoalRules.cost(g) != null && GoalRules.canAct(g);
    final held = _c.now.difference(_heldSince ??= _c.now).abs();
    if (busy && held < lessonHold) return;
    // Nor over the loading card: there is nothing to point at yet.
    if (home.worldHomeKey.currentState?.arriving ?? false) return;
    _heldSince = null;
    _startLesson(due.id);
  }

  void _play(String tag, List<GuideStep> steps) {
    if (tag == _tag && identical(steps, _steps)) return;
    setState(() {
      _tag = tag;
      _steps = steps;
    });
    // The first upgrade is bought: back to the town (2.0).
    if (tag.startsWith('tut-${GameState.tutorialHire}') &&
        home.selected != null &&
        !tag.contains('again')) {
      WidgetsBinding.instance.addPostFrameCallback((_) => home.select(null));
    }
    // While her finger points at something, no news talks over it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(newsHoldProvider.notifier).hold('luma', on: _steps.isNotEmpty);
    });
  }

  // ------------------------------------------------------------ the tutorial

  static String _tutTag(GameState g, int step) =>
      canDo(g, step) ? 'tut-$step' : 'tut-$step-wait';

  /// Whether step [step]'s target exists yet (the Post is built, someone
  /// can be hired).
  /// Steps 3 and 4 wait until the player can afford them: the map stays
  /// free to play meanwhile.
  static bool canDo(GameState g, int step) => switch (step) {
    // Not before there is something to spin, or to send.
    1 => !(g.well.running && g.well.stock <= 0),
    2 =>
      Pipeline.postOpen(g) &&
          (g.porch > 0 || g.post.running || !g.looms.any((l) => l.running)),
    3 =>
      StationRules.canBuyLevel(g, StationId.well) ||
          StationRules.canBuyLevel(g, StationId.post) ||
          Engine.canBuy(g, 0, BuyMode.x1),
    4 =>
      Engine.canHire(g, 0) ||
          StationRules.canHireKeeper(g, StationId.well) ||
          StationRules.canHireKeeper(g, StationId.post),
    _ => true,
  };

  List<GuideStep> _tutorialSteps(GameState g, int step, {required bool again}) {
    if (!canDo(g, step)) return _none;
    final target = _tutorialTarget(step);
    final doIt = switch (step) {
      0 => 'Tap the well!',
      1 => 'Tap the loom!',
      2 => 'Tap the Dream Post!',
      3 => home.selected == null ? 'Tap the green arrow!' : 'Tap Upgrade!',
      _ => 'Tap Hire!',
    };
    if (again) {
      final line = switch (step) {
        0 => 'Tap the well!',
        1 => 'First moonlight from the well, then tap the loom.',
        2 => 'First spin a dream, then tap the Dream Post.',
        3 =>
          home.selected == null ? 'Tap the green arrow.' : 'Now tap Upgrade!',
        _ => 'Now tap Hire!',
      };
      return [
        GuideStep(
          id: 'tut-$step-again-$_again',
          targetResolver: target,
          lines: [LumaLine(line, LumaMood.happy)],
          doIt: doIt,
          waitForTarget: true,
        ),
      ];
    }
    return [
      GuideStep(
        id: 'tut-$step',
        targetResolver: target,
        // One short line each: the finger and the town say the rest.
        lines: [
          switch (step) {
            0 => const LumaLine('Tap the well to fill it with moonlight.'),
            1 => const LumaLine('Moonlight becomes dreams.'),
            2 => const LumaLine(
              'Sleepers pay for dreams with golden dreamlight. It buys everything!',
              LumaMood.happy,
            ),
            3 => const LumaLine('A green arrow: you can make this better!'),
            _ => const LumaLine(
              'Tired of tapping? Hire someone who does it for you!',
              LumaMood.happy,
            ),
          },
        ],
        doIt: doIt,
        waitForTarget: true,
      ),
    ];
  }

  /// Where each step points. Followed every frame, so it moves with the
  /// pipeline: no moonlight yet points back at the well, an open card
  /// points at its button.
  GuideTargetResolver _tutorialTarget(int step) => (overlay) {
    if (!mounted) return null;
    final g = ref.read(gameProvider).game;
    if (g == null) return null;
    String sprite;
    switch (step) {
      case 0:
        sprite = 'well';
      case 1:
        sprite = g.well.stock > 0 || g.looms[0].running ? 'loom_0' : 'well';
      case 2:
        sprite = g.porch > 0 || g.looms.any((l) => l.running)
            ? 'post'
            : g.well.stock > 0
            ? 'loom_0'
            : 'well';
      case 3:
        // The slowest step when it is affordable, else whatever is.
        final slow = Engine.stationRates(g, _c.now).bottleneck;
        bool can(StationId id) => id == StationId.looms
            ? Engine.canBuy(g, 0, BuyMode.x1)
            : StationRules.canBuyLevel(g, id);
        final pick = can(slow)
            ? slow
            : flowStations.firstWhere(can, orElse: () => slow);
        sprite = pick == StationId.looms ? 'loom_0' : pick.name;
        // Its card open: point at its Upgrade button (the peek strip has
        // one too).
        if (home.selected?.spriteId == sprite) {
          final r = _inPanel(home.upgradeKey, overlay);
          if (r != null) return r;
        }
        return _badgeRect(sprite, overlay) ?? _spriteRect(sprite, overlay);
      default:
        sprite = Engine.canHire(g, 0)
            ? 'loom_0'
            : StationRules.canHireKeeper(g, StationId.well)
            ? 'well'
            : 'post';
        if (home.selected?.spriteId == sprite) {
          // Hire lives on the whole card: open it out from a peek.
          if (home.panelSize == PanelSize.peek) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => home.growPanel(),
            );
            return null;
          }
          final r = _inPanel(home.hireKey, overlay);
          if (r != null) return r;
        }
        return _badgeRect(sprite, overlay) ?? _spriteRect(sprite, overlay);
    }
    return _spriteRect(sprite, overlay);
  };

  /// A circle round sprite [id]'s upgrade badge (which opens its card).
  Rect? _badgeRect(String id, RenderBox overlay) {
    final state = home.worldHomeKey.currentState;
    if (_chipRect(id, overlay) case final r?) return r;
    final p = state?.badgeOf(id);
    final box = home.worldHomeKey.currentContext?.findRenderObject();
    if (p == null || box is! RenderBox || !box.attached) return null;
    final c = overlay.globalToLocal(box.localToGlobal(p));
    final r = Rect.fromCircle(center: c, radius: 26);
    if (!(Offset.zero & overlay.size).deflate(24).contains(c)) {
      // Off screen: let the sprite circle bring the camera round.
      return null;
    }
    return r;
  }

  /// The buy side of sprite [id]'s price tag (2.0), if it is out.
  Rect? _chipRect(String id, RenderBox overlay) {
    final ctx = home.chipKeys[id]?.currentContext;
    final box = ctx?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return overlay.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
  }

  /// The button under [key] on the open station card, scrolled into view
  /// first when the card is taller than its panel (big text, small phone).
  Rect? _inPanel(GlobalKey key, RenderBox overlay) {
    final r = GuideTargets.widget(key)(overlay);
    final ctx = key.currentContext;
    if (r == null || ctx == null) return r;
    final scroll = Scrollable.maybeOf(ctx);
    final box = scroll?.context.findRenderObject();
    if (scroll == null || box is! RenderBox || !box.hasSize) return r;
    final view = MatrixUtils.transformRect(
      box.getTransformTo(overlay),
      Offset.zero & box.size,
    );
    if (view.inflate(1).contains(r.topLeft) &&
        view.inflate(1).contains(r.bottomRight)) {
      return r;
    }
    unawaited(Scrollable.ensureVisible(ctx, alignment: 0.5));
    return null;
  }

  Rect? _spriteRect(String id, RenderBox overlay, {double radius = 50}) {
    final state = home.worldHomeKey.currentState;
    final s = state?.town.scene.byId(id);
    final p = s?.pos ?? TownMap.stationPointOf(id);
    if (p == null) return null;
    return _inView(
      p,
      GuideTargets.world(
        worldKey: home.worldHomeKey,
        camera: home.camera,
        point: p,
        radius: radius,
        lift: 0.55,
      )(overlay),
      overlay,
    );
  }

  DateTime? _lastRefly;

  /// A circle off screen (the camera was dragged, a walker wandered) brings
  /// the camera back to it rather than pointing at nothing.
  Rect? _inView(WorldPoint p, Rect? r, RenderBox overlay) {
    if (r == null || !overlay.hasSize) return r;
    final view = (Offset.zero & overlay.size).deflate(24);
    if (view.contains(r.center)) return r;
    final now = DateTime.now();
    final last = _lastRefly;
    if (last == null || now.difference(last) > const Duration(seconds: 1)) {
      _lastRefly = now;
      home.flyTo(p);
    }
    return null;
  }

  void _onFinished(bool skipped) {
    final tag = _tag;
    if (tag.startsWith('tut-')) {
      if (skipped) {
        _finishing = true;
        _c.finishTutorial(skipped: true);
        _play('', _none);
        return;
      }
      // The overlay saw the target tapped; the engine decides whether
      // the step is done. If not (the loom had no moonlight yet), Luma
      // nudges again.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _tag != tag) return;
        final g = _g;
        if (g.tutorialStep >= GameState.tutorialDone) return _update();
        final step = g.tutorialStep;
        if (!tag.startsWith('tut-$step')) return _update();
        _again++;
        _play('tut-$step-again-$_again', _tutorialSteps(g, step, again: true));
      });
      return;
    }
    if (tag.startsWith('lesson-')) {
      _c.markLessonSeen(tag.substring(7));
    }
    _lastLessonEnd = _c.now;
    _play('', _none);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  // ------------------------------------------------------------- lessons

  void _startLesson(String engineId, {bool replay = false}) {
    final lesson = lessonForEngine(engineId);
    final point = _targetPoint(lesson.target);
    if (point != null) {
      final district = lesson.target.startsWith('district:');
      home.select(null);
      home.flyTo(point, zoom: district ? 0.85 : 1.0);
    }
    _play(
      '${replay ? 'replay' : 'lesson'}-$engineId',
      // One sentence when she speaks up; all of it when asked (1.8).
      lessonSteps(lesson, _lessonTarget(lesson.target), short: !replay),
    );
  }

  WorldPoint? _targetPoint(String target) {
    final (kind, name) = _split(target);
    return switch (kind) {
      'district' => TownMap.centreOf(_district(name)),
      'station' =>
        home.worldHomeKey.currentState?.town.scene
                .byId(_stationSprite(name))
                ?.pos ??
            TownMap.stationPointOf(_stationSprite(name)),
      'moment' => _momentSprite(name)?.pos,
      _ => null,
    };
  }

  static (String, String) _split(String target) {
    final i = target.indexOf(':');
    return i < 0
        ? (target, '')
        : (target.substring(0, i), target.substring(i + 1));
  }

  static DistrictId _district(String name) => switch (name) {
    'loomworks' => DistrictId.works,
    'boulevard' => DistrictId.boulevard,
    'market' => DistrictId.market,
    'hill' => DistrictId.hill,
    'edge' => DistrictId.edge,
    'gate' => DistrictId.gate,
    _ => DistrictId.square,
  };

  static String _stationSprite(String name) => switch (name) {
    'wellkeeper' => 'keeper_well',
    'dock' => 'post',
    _ => name,
  };

  WorldSprite? _momentSprite(String kind) {
    final state = home.worldHomeKey.currentState;
    if (state == null) return null;
    final g = _g;
    final want = switch (kind) {
      'falling_star' => MomentKind.fallingStar,
      'lost_sleepwalker' => MomentKind.sleepwalker,
      'jam' => MomentKind.jammedLoom,
      'merchant' => MomentKind.merchant,
      'nightmare' => MomentKind.nightmare,
      'lucid' => MomentKind.lucid,
      _ => null,
    };
    if (want == null) return null;
    for (final m in Engine.moments(g, _c.now)) {
      if (m.kind != want) continue;
      final s =
          state.town.scene.byId('moment_${m.seq}') ??
          state.town.scene.byId('moment_${m.seq}_0');
      if (s != null) return s;
    }
    return null;
  }

  GuideTargetResolver _lessonTarget(String target) {
    final (kind, name) = _split(target);
    switch (kind) {
      case 'station':
        return (o) => _spriteRect(_stationSprite(name), o);
      case 'district':
        return (o) {
          final p = TownMap.centreOf(_district(name));
          return _inView(
            p,
            GuideTargets.world(
              worldKey: home.worldHomeKey,
              camera: home.camera,
              point: p,
              radius: 110,
              lift: 0.6,
            )(o),
            o,
          );
        };
      case 'moment':
        return (o) {
          final s = _momentSprite(name);
          if (s == null) return null;
          return _inView(
            s.pos,
            GuideTargets.world(
              worldKey: home.worldHomeKey,
              camera: home.camera,
              point: s.pos,
              radius: 40,
            )(o),
            o,
          );
        };
      case 'button':
        return (o) =>
            GuideTargets.widget(home.hireKey)(o) ?? _spriteRect('well', o);
      case 'tab':
        final i = switch (name) {
          'build' => HomeTabs.build,
          'moon_tree' => HomeTabs.upgrades,
          'cards' => HomeTabs.keepers,
          'shop' => HomeTabs.shop,
          _ => null,
        };
        if (i == null) return GuideTargets.none;
        return GuideTargets.widget(home.navKeys[i]);
    }
    return GuideTargets.none;
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProvider, (prev, next) {
      if (prev?.game?.tutorialStep != next.game?.tutorialStep ||
          prev?.tab != next.tab ||
          prev?.game?.islands.place != next.game?.islands.place ||
          prev?.welcomeBack != next.welcomeBack ||
          !identical(prev?.game?.unlocked, next.game?.unlocked) ||
          _tag.isEmpty ||
          _tag.endsWith('-wait')) {
        _update();
      }
    });
    ref.listen(lumaReplayProvider, (_, next) {
      if (next != null) _update();
    });
    // Only what changes the layout here: not every tick of the game.
    final introDue = ref.watch(
      gameProvider.select((m) => LumaGuideState.introDueIn(m.game!)),
    );
    final step = ref.watch(gameProvider.select((m) => m.game!.tutorialStep));
    final away = ref.watch(gameProvider.select(_away));
    final waiting =
        _tag.endsWith('-wait') && !away && step < GameState.tutorialDone;
    return Stack(
      fit: StackFit.expand,
      children: [
        LessonPlayer(
          key: const Key('luma-guide'),
          steps: _steps,
          active: _steps.isNotEmpty,
          onFinished: _onFinished,
          onSettings: () =>
              showGameSheet<void>(context, (_) => const SettingsSheet()),
          child: widget.child,
        ),
        if (waiting)
          Positioned(
            left: 12,
            right: 12,
            // Above the dock and the goals row in the bottom right.
            bottom: MediaQuery.paddingOf(context).bottom + 20,
            // Not over an open station card: it would hide the Upgrade
            // button. This sits outside the Scaffold, so it brings its own
            // Material (bare text gets a yellow underline).
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.home, widget.home.camera]),
              builder: (_, _) => widget.home.selected != null
                  ? const SizedBox.shrink()
                  : Padding(
                      // Room for the Center button once the map has moved.
                      padding: EdgeInsets.only(
                        right: CenterButton.lost(widget.home) ? 52 : 0,
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: _WaitChip(step: step),
                      ),
                    ),
            ),
          ),
        if (introDue)
          Positioned.fill(
            child: IntroStory(
              key: const Key('intro-story'),
              onDone: () {
                _c.markIntroSeen();
                WidgetsBinding.instance.addPostFrameCallback((_) => _update());
              },
            ),
          ),
      ],
    );
  }
}

/// While a tutorial step waits on the town (the Post is still being
/// built), Luma says what is coming, without blocking the map.
class _WaitChip extends ConsumerWidget {
  const _WaitChip({required this.step});

  final int step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final next = Engine.nextUnlock(g);
    // What to do now, how far it is, and what it brings.
    final (String text, double share, String picture) = switch (step) {
      1 => (
        'Drawing moonlight…',
        g.well.progress / Stations.wellCycleSeconds,
        'props/${Goods.moon}',
      ),
      2 when Pipeline.postOpen(g) => (
        'Spinning a dream…',
        g.looms[0].progress,
        'props/${Goods.dream}',
      ),
      2 => (
        'Spin more dreams: the Dream Post is coming!',
        next?.def.id == 'post' ? next!.fraction : 1.0,
        'props/${Goods.dream}',
      ),
      3 => (
        'Send dreams, earn light!',
        g.dreamlight /
            math.max(1, StationRules.levelCost(g, StationId.well) ?? 1),
        'props/${Goods.light}',
      ),
      _ => (
        'Earn light to hire your first helper!',
        // Both earned and in hand: the bar never jumps back when the
        // helper is there and the light went into upgrades (1.8).
        math.min(
          UnlockRules.isOpen(g, 'loom_helper') ? 1 : (next?.fraction ?? 0),
          g.dreamlight / math.max(1, Economy.helperCostFor(g, 0)),
        ),
        'portraits/portrait_wellkeeper_l1',
      ),
    };
    final dismissals = ref.watch(chipDismissalsProvider);
    final content = 'wait-$step-${next?.def.id}';
    if (dismissals['luma-wait'] == content) return const SizedBox.shrink();
    return Dismissible(
      key: ValueKey(content),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => ref
          .read(chipDismissalsProvider.notifier)
          .dismiss('luma-wait', content),
      child: Container(
        key: const Key('luma-wait'),
        padding: const EdgeInsets.fromLTRB(6, 0, 0, 0),
        decoration: BoxDecoration(
          color: const Color(0xEE2F2468),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Palette.moonGold.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            IslandPic(picture, height: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(text, style: baloo(15, weight: 700, height: 1.15)),
                    const SizedBox(height: 5),
                    SoftBar(
                      key: const Key('luma-wait-bar'),
                      value: share.clamp(0.0, 1.0),
                      height: 8,
                    ),
                  ],
                ),
              ),
            ),
            Semantics(
              button: true,
              label: tr('Close'),
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('luma-wait-close'),
                behavior: HitTestBehavior.opaque,
                onTap: () => ref
                    .read(chipDismissalsProvider.notifier)
                    .dismiss('luma-wait', content),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Palette.textDim,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
