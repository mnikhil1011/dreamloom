import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/bounce.dart';
import '../widgets/banners.dart';
import '../../app/game_controller.dart';
import '../islands/folk_bubble.dart';
import '../../app/theme.dart';
import '../../config/goals.dart';
import '../../config/landmarks.dart';
import '../../config/roster.dart';
import '../../config/venues.dart';
import '../../config/stations.dart';
import '../../config/taps.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../world/frame_budget.dart';
import '../world/sprite_bank.dart';
import '../world/world_camera.dart';
import '../world/crew.dart';
import '../world/world_scene.dart';
import '../world/world_painter.dart';
import '../social/friends_button.dart';
import '../widgets/town_backdrop.dart';
import '../islands/cove_sheet.dart';
import '../islands/world_map.dart';
import '../widgets/common.dart';
import '../widgets/offer_strip.dart';
import '../world/world_view.dart';
import '../../config/minigames.dart';
import '../companions/active_companion_overlay.dart';
import '../islands/island_art.dart';
import '../build/build_sheet.dart';
import '../build/landmark_sheet.dart';
import '../build/builder_look.dart';
import 'ask_luma.dart';
import 'calm.dart';
import 'flow_strip.dart';
import 'home_controller.dart';
import 'hud.dart' show nextUnlockText;
import 'minigame_entry.dart';
import 'resources.dart';
import 'sprite_source.dart';
import 'station_cards.dart';
import 'town_bubbles.dart';
import 'upgrade_chip.dart';
import 'town_map.dart';
import '../screens/dialogs.dart' show ChestDialog;
import 'venue_sheet.dart';
import '../week/week_sheet.dart';
import 'welcome_show.dart';
import '../widgets/town_dock.dart';
import '../../ui/widgets/txt.dart';

/// The Town tab: the big night map with every station on it, the HUD
/// chips, the station card panel, floating numbers, the district reveal
/// and Welcome back.
class WorldHome extends ConsumerStatefulWidget {
  const WorldHome({super.key, required this.home, this.animate = true});

  final HomeController home;

  /// False in widget tests: time is frozen and the camera jumps.
  final bool animate;

  @override
  ConsumerState<WorldHome> createState() => WorldHomeState();
}

/// A number or word floating up from a spot on the map.
class _Pop {
  _Pop(
    this.text,
    this.at,
    this.color,
    this.born, {
    this.big = false,
    this.toCounter = false,
    this.goods,
  });
  final String text;

  /// What was made, as a small picture before the number.
  final String? goods;
  final WorldPoint at;
  final Color color;
  final double born;
  final bool big;

  /// Flies up to the dreamlight counter instead of fading in place.
  final bool toCounter;
}

class WorldHomeState extends ConsumerState<WorldHome>
    with SingleTickerProviderStateMixin {
  SpriteBank? _bank;

  /// The town's pictures while it is on screen: a visit to a friend's
  /// town uses the same ones instead of loading them twice.
  static SpriteBank? sharedBank;
  final town = TownScene();
  final budget = FrameBudget();
  final _pops = <_Pop>[];
  // Effect time: the ticker's elapsed time, kept across its stops.
  double _fxBase = 0;
  double _fxTime = 0;
  // Repaints the pops each effect frame without rebuilding the map.
  final _fxFrame = ValueNotifier<int>(0);
  late final Ticker _fx = createTicker((elapsed) {
    _fxTime = _fxBase + elapsed.inMicroseconds / 1e6;
    _expire();
    _fxFrame.value++;
    if (_pops.isEmpty) {
      _fx.stop();
      _fxBase = _fxTime;
    }
  });
  Timer? _fxTimer;

  void _expire() =>
      _pops.removeWhere((p) => _now - p.born > (p.big ? 2.2 : 1.4));

  /// Runs the effects: animated, or with reduced motion held still and
  /// cleared by a timer (no frames in between).
  void _runFx() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduce) {
      if (!_fx.isActive) _fx.start();
      return;
    }
    _fxTimer?.cancel();
    _fxTimer = Timer(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      setState(_pops.clear);
    });
  }

  Map<String, int> _levels = {};

  /// Into the one line of news under the bars; [answer] to a tap.
  void _say(
    String id,
    String text, {
    bool answer = false,
    Duration life = const Duration(milliseconds: 3200),
  }) => ref
      .read(newsProvider.notifier)
      .say(News(id, text, answer: answer, life: life));

  /// Said once a visit: the next thing is a while away, so it is a good
  /// moment to put the phone down (1.8). Never a nudge to come back.
  /// Not while the hand still has something to buy, and only if the wait
  /// stays long: what the hand buys can halve it within a minute.
  bool _saidRest = false;
  DateTime? _stay;
  DateTime? _longSince;

  static const _staysLong = Duration(seconds: 90);

  void _restWell(GameState g) {
    final c = ref.read(gameProvider.notifier);
    if (c.stayStart != _stay) {
      _stay = c.stayStart;
      _saidRest = false;
      _longSince = null;
    }
    final here = _stay;
    if (here == null || _saidRest || !Calm.numbers(g)) {
      return;
    }
    final wait = GoalRules.waitSeconds(g, c.now);
    if (wait == null || wait < GoalRules.restSeconds) {
      _longSince = null;
      return;
    }
    final long = _longSince ??= c.now;
    if (c.now.difference(long) < _staysLong) return;
    if (c.now.difference(here) < const Duration(minutes: 3)) return;
    if (GoalRules.bestBuy(g, c.now) != null) return;
    if (ref.read(gameProvider).welcomeBack != null) return;
    _saidRest = true;
    _say(
      'rest-well',
      tr('All cosy! Your helpers have it from here. Rest well.'),
      life: const Duration(seconds: 6),
    );
  }

  bool _loadFailed = false;
  late final AppLifecycleListener _away;

  HomeController get home => widget.home;
  double get _now => _fxTime;
  WorldViewState? get _view => home.worldKey.currentState;

  @override
  void initState() {
    super.initState();
    home.animate = widget.animate;
    home.addListener(_onHome);
    // Back from another app, the wait for the next picture begins anew.
    _away = AppLifecycleListener(onHide: () => _arrivingSince = null);
    final g = ref.read(gameProvider).game!;
    town.sync(g, ref.read(gameProvider.notifier).now);
    _levels = _fingerprint(g);
    // The first change after opening gets its pops and tier-ups too.
    _prev = g;
    unawaited(_loadBank());
  }

  Future<void> _loadBank() async {
    try {
      final bank = await ref.read(spriteBankLoaderProvider)();
      if (!mounted) {
        bank.dispose();
        return;
      }
      town.manifest = bank.manifest;
      final g = ref.read(gameProvider).game;
      if (g != null) town.sync(g, ref.read(gameProvider.notifier).now);
      sharedBank = bank;
      IslandPic.shapes = bank.manifest;
      setState(() => _bank = bank);
    } catch (e) {
      debugPrint('Sprite bank failed to load: $e');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _retry() {
    // What passed before this try is no waiting for it.
    _arrivingSince = null;
    setState(() => _loadFailed = false);
    unawaited(_loadBank());
  }

  void _onHome() {
    final r = home.selected;
    if (r != null && mounted) {
      // Its "New" tag has done its job.
      ref.read(gameProvider.notifier).markHint(NewTag.hint(r.spriteId));
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _away.dispose();
    _gaveUp.dispose();
    _hold?.cancel();
    _pillTimer?.cancel();
    for (final t in _showTimers) {
      t.cancel();
    }
    home.removeListener(_onHome);
    _fxTimer?.cancel();
    _fx.dispose();
    _fxFrame.dispose();
    if (identical(sharedBank, _bank)) sharedBank = null;
    _bank?.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- syncing

  /// Levels that, when they grow, the map celebrates.
  static Map<String, int> _fingerprint(GameState g) => {
    'well': g.well.level,
    'post': g.post.level * 1000 + g.post.carriers * 10 + g.post.speed,
    for (var i = 0; i < g.looms.length; i++) 'loom_$i': g.looms[i].level,
    for (var i = 0; i < g.looms.length; i++)
      'helper_$i': g.looms[i].hasHelper ? 1 : 0,
    for (final id in keeperStations)
      'keeper_${id.name}': g.station(id).keeper ? g.station(id).keeperLevel : 0,
    'works': Machine.values.fold(
      0,
      (a, m) => a * 100 + g.station(StationId.works).track(m),
    ),
    for (final id in supportStations) id.name: g.station(id).level,
  };

  GameState? _prev;

  void _sync(GameState g) {
    final now = ref.read(gameProvider.notifier).now;
    final prev = _prev;
    _prev = g;
    if (prev != null) _gainPops(prev, g);
    final ev = town.sync(g, now);
    final bank = _bank;
    if (ev.namesChanged && bank != null) {
      unawaited(bank.ensure(town.scene.spriteNames));
    }
    for (final d in ev.opened) {
      _reveal(d);
    }
    if (prev != null) _tierUps(prev, g);
    if (widget.animate && !Calm.learning(g)) {
      earnings(g, now);
      _easeBack(now);
    }
    _finished(g);
    _explainResource(g);
    _restWell(g);
    final levels = _fingerprint(g);
    levels.forEach((id, v) {
      final before = _levels[id] ?? 0;
      // The Moon Well, the Post and the looms have their own tier-up show.
      final flow = id == 'well' || id == 'post' || id.startsWith('loom_');
      if (v > before) {
        _celebrate(
          id,
          g,
          was: prev,
          grew: !flow && ev.grew.contains(_spriteFor(id)),
        );
      }
    });
    _levels = levels;
  }

  /// When a hand cycle ends, what it made floats up, named: "+6
  /// moonlight", "+1 dream", "+12 dreamlight" (keeper stations stay quiet).
  void _gainPops(GameState a, GameState b) {
    bool ended(double p0, bool r0, double p1, bool r1) =>
        r0 && (!r1 || p1 < p0);
    if (!b.well.keeper &&
        ended(
          a.well.progress,
          a.well.running,
          b.well.progress,
          b.well.running,
        )) {
      final got = b.well.stock - a.well.stock;
      if (got > 0) {
        final at = TownMap.well;
        pop(
          tr('+{0} moonlight', [formatNumber(got)]),
          WorldPoint(at.x, at.z, 2.1),
          color: const Color(0xFFB8E8FF),
        );
        _fly(
          Goods.moon,
          WorldPoint(at.x, at.z, 0.4),
          const WorldPoint(-0.85, 0.95),
        );
      }
    }
    for (var i = 0; i < b.looms.length && i < a.looms.length; i++) {
      final l0 = a.looms[i], l1 = b.looms[i];
      final plot = TownMap.loomPlots[i];
      if (l1.perfect && !l0.perfect) {
        pop(
          'Perfect! +20% dreams',
          WorldPoint(plot.x, plot.z, 2.3),
          color: Palette.moonGold,
        );
      }
      if (l1.hasHelper ||
          !ended(l0.progress, l0.running, l1.progress, l1.running)) {
        continue;
      }
      final made = b.stats.woven - a.stats.woven;
      final c = ref.read(gameProvider.notifier);
      final lucky = l1.luckyMs != l0.luckyMs;
      if (lucky) {
        _view?.sparks(
          WorldPoint(plot.x, plot.z, 0.8),
          count: 36,
          color: Palette.moonGold,
          cap: budget.particleCap,
          speed: 320,
        );
        // After this build of the listeners: it changes nothing here.
        scheduleMicrotask(c.luckyFeedback);
      }
      final gain = made >= 1
          ? tr('+{0} {1}', [formatNumber(made), made == 1 ? 'dream' : 'dreams'])
          : tr('+dreams');
      pop(
        lucky ? tr('Lucky! {0}', [gain]) : gain,
        WorldPoint(plot.x, plot.z, 2.3),
        color: lucky ? Palette.moonGold : Color(Engine.loomDef(b, i).color),
        big: lucky,
      );
      // The dream hops over to the Post, where dreams go.
      _fly(Goods.dream, plot, TownMap.pile, seconds: 0.8);
    }
    if (!b.post.keeper &&
        ended(
          a.post.progress,
          a.post.running,
          b.post.progress,
          b.post.running,
        )) {
      final got = b.totalEarned - a.totalEarned;
      if (got > 0) {
        final at = TownMap.post;
        pop(
          tr('+{0} dreamlight', [Economy.format(got, b)]),
          WorldPoint(at.x, at.z, 2.5),
          color: Palette.moonGold,
          big: true,
          toCounter: true,
        );
      }
    }
  }

  /// Tier-ups between [a] and [b] (the Moon Well, the Post, each loom):
  /// each gets its show.
  void _tierUps(GameState a, GameState b) {
    if (a.town != b.town) return;
    void check(String sprite, StationId id, int before, int after) {
      final t0 = Tiers.of(before), t1 = Tiers.of(after);
      // What builders made has its show when it is looked at.
      if (b.growth.fresh.contains(sprite)) return;
      if (t1 > t0 && before > 0) tierUp(sprite, id, t1);
    }

    check('well', StationId.well, a.well.level, b.well.level);
    check('post', StationId.post, a.post.level, b.post.level);
    for (var i = 0; i < b.looms.length && i < a.looms.length; i++) {
      check('loom_$i', StationId.looms, a.looms[i].level, b.looms[i].level);
    }
  }

  /// Places whose district just rolled its mist back: that was their show.
  final _revealed = <String>{};
  bool _showing = false;

  /// What builders finished gets its moment, one at a time, once the town
  /// is on screen with nothing over it.
  void _finished(GameState g) {
    if (g.growth.fresh.isEmpty || _showing) return;
    final id = g.growth.fresh.first;
    final m = ref.read(gameProvider);
    if (m.tab != HomeTabs.town ||
        g.islands.place != null ||
        m.welcomeBack != null ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(gameProvider.notifier).seenBuild(id);
      if (!_revealed.remove(id)) _showBuilt(id);
      if (!home.animate) {
        _showing = false;
        return;
      }
      _showTimers.add(
        Timer(const Duration(milliseconds: 2600), () => _showing = false),
      );
    });
  }

  void _showBuilt(String id) {
    final g = ref.read(gameProvider).game!;
    final at = TownMap.sitePoint(id);
    final loom = Roster.loomOf(id);
    final flow = loom >= 0 ? StationId.looms : Roster.stationOf(id);
    final level = loom >= 0
        ? g.looms[loom].level
        : flow == null
        ? 1
        : g.station(flow).level;
    if (home.selected == null) {
      home.flyTo(at, zoom: math.max(1.1, home.camera.zoom));
    }
    if (level > 1 && flow != null && Tiers.doubles.containsKey(flow)) {
      return tierUp(id, flow, Tiers.of(level));
    }
    _view?.sparks(
      WorldPoint(at.x, at.z, 0.9),
      count: 44,
      color: Palette.moonGold,
      cap: budget.particleCap,
      speed: 360,
    );
    _view?.poke(id, count: 20);
    pop(
      tr('{0}!', [tr(buildingName(g, id))]),
      WorldPoint(at.x, at.z, 2.3),
      color: Palette.moonGold,
      big: true,
    );
    for (final m in town.scene.crew) {
      m.cheer();
    }
  }

  final _showTimers = <Timer>[];

  /// The tier-up show (1.4), about 2 s: scaffolding and dust, the new
  /// look pops in with a bounce and sparkles, its x2 floats over it, and the
  /// camera leans in a little.
  void tierUp(String sprite, StationId id, int tier) {
    final s = town.scene.byId(sprite);
    if (s == null) return;
    final view = _view;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final at = s.pos;
    // What it brings, right over the building that grew.
    pop(
      tr('x2 {0}!', [Tiers.doubles[id]!]),
      WorldPoint(at.x, at.z, 2.3),
      big: true,
    );
    final bank = _bank;
    if (bank != null) unawaited(bank.ensure(['prop_scaffold']));
    if (view != null && !reduce && home.animate) {
      s.tierUpAt = view.time;
      final zoom = home.camera.zoom;
      home.flyTo(
        at,
        zoom: math.min(1.6, zoom * 1.15),
        duration: const Duration(milliseconds: 500),
      );
      // Dust as the scaffold comes down, sparkles as the new look lands.
      _showTimers
        ..add(
          Timer(const Duration(milliseconds: 500), () {
            _view?.sparks(
              WorldPoint(at.x, at.z, 0.2),
              count: 22,
              color: const Color(0xFFBDB2A0),
              cap: budget.particleCap,
              speed: 160,
            );
          }),
        )
        ..add(
          Timer(const Duration(milliseconds: 1200), () {
            _view?.sparks(
              WorldPoint(at.x, at.z, 0.9),
              count: 26,
              color: Palette.moonGold,
              cap: budget.particleCap,
              speed: 340,
            );
          }),
        )
        ..add(
          Timer(const Duration(milliseconds: 2200), () {
            if (!mounted) return;
            s.tierUpAt = null;
            home.flyTo(
              at,
              zoom: zoom,
              duration: const Duration(milliseconds: 600),
            );
          }),
        );
    }
  }

  /// Luma names each resource the first time it is earned (1.4), one at
  /// a time, once the tutorial's first steps are done.
  void _explainResource(GameState g) {
    if (g.tutorialStep < 3 || ref.read(newsProvider).isNotEmpty) return;
    final r = resourceToExplain(g);
    if (r == null) return;
    _say('luma-${r.name}', tr('Luma: {0}', [r.luma]));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(gameProvider.notifier).markHint(r.hint);
      setState(() {});
    });
  }

  String _spriteFor(String id) {
    if (id.startsWith('keeper_')) return id;
    if (id.startsWith('helper_')) return 'loom_${id.substring(7)}';
    return switch (id) {
      'library' => 'library',
      _ => id,
    };
  }

  void _celebrate(String id, GameState g, {GameState? was, bool grew = false}) {
    final first =
        id.startsWith('helper_') ||
        id.startsWith('keeper_') &&
            g.station(StationId.values.byName(id.substring(7))).keeperLevel ==
                1;
    if (first) {
      final at = id.startsWith('helper_')
          ? 'loom_${id.substring(7)}'
          : id.substring(7);
      return _arrives(id, at, g);
    }
    final sprite = _spriteFor(id);
    final s = town.scene.byId(sprite);
    if (s == null) return;
    final (gain, star) = _gained(sprite, was, g);
    // A new look has a show of its own.
    if (star && _newLook(sprite, was!, g)) return;
    if (star) {
      // The doubling: the bar at its foot bursts (2.0).
      _view?.poke(sprite, count: 14);
      _view?.sparks(
        WorldPoint(s.pos.x, s.pos.z, 0.5),
        count: 42,
        color: Palette.moonGold,
        cap: budget.particleCap,
        speed: 340,
      );
      return pop(
        'x2!',
        WorldPoint(s.pos.x, s.pos.z, 1.6),
        color: Palette.moonGold,
        big: true,
      );
    }
    final text = grew ? 'New storey!' : gain ?? 'Better!';
    _view?.poke(sprite, count: grew ? 28 : 14);
    if (grew) {
      _view?.sparks(
        s.pos,
        count: 18,
        color: const Color(0xFFB8F0FF),
        cap: budget.particleCap,
        speed: 320,
      );
    }
    pop(text, WorldPoint(s.pos.x, s.pos.z, 1.6), big: grew);
  }

  /// What building [sprite] makes more than in [was] ("+12%"), and whether
  /// it just doubled.
  (String?, bool) _gained(String sprite, GameState? was, GameState g) {
    final r = StationRef.fromSprite(sprite);
    if (was == null ||
        r == null ||
        !ChipOffer.flow.contains(r.station) ||
        r.station == StationId.looms && r.loom >= was.looms.length) {
      return (null, false);
    }
    int stars(GameState s) => StepUps.stars(s, r.station, loom: r.loom);
    final now = ref.read(gameProvider.notifier).now;
    final a = StepUps.makes(was, r.station, r.loom, now);
    final b = StepUps.makes(g, r.station, r.loom, now);
    final more = a <= 0 ? 0 : ((b / a - 1) * 100).round();
    return (more > 0 ? '+$more%' : null, stars(g) > stars(was));
  }

  static bool _newLook(String sprite, GameState was, GameState g) {
    final r = StationRef.fromSprite(sprite)!;
    int tier(GameState s) => Tiers.of(
      r.station == StationId.looms
          ? s.looms[r.loom].level
          : StationRules.level(s, r.station),
    );
    return tier(g) > tier(was);
  }

  /// Who waits in a crate for a tap: the newcomer's id, and where.
  final _crates = <String, String>{};

  /// Someone new comes in a crate (2.0): a tap lets them out; left alone,
  /// it opens by itself. While Luma teaches they come right away.
  void _arrives(String crew, String building, GameState g) {
    if (!widget.animate || Calm.learning(g)) return hired(crew, building);
    deliver(crew, building);
  }

  @visibleForTesting
  void deliver(String crew, String building) {
    home.select(null);
    setState(() => _crates[crew] = building);
    _showTimers.add(Timer(const Duration(seconds: 5), () => unpack(crew)));
  }

  void unpack(String crew) {
    if (!mounted) return;
    final building = _crates[crew];
    if (building == null) return;
    setState(() => _crates.remove(crew));
    hired(crew, building);
  }

  Widget _crate(String crew, String building) => ListenableBuilder(
    listenable: home.camera,
    builder: (context, _) {
      final p = town.scene.byId(building)?.pos;
      if (p == null) return const SizedBox.shrink();
      final at = home.camera.toScreen(WorldPoint(p.x, p.z, 0.4));
      return Stack(
        children: [
          Positioned(
            left: at.dx - 40,
            top: at.dy - 40,
            width: 80,
            height: 80,
            child: Semantics(
              button: true,
              label: tr('Open the crate'),
              excludeSemantics: true,
              onTap: () => unpack(crew),
              child: Bounce(
                key: Key('crate-$crew'),
                onTap: () => unpack(crew),
                child: const Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Center(child: IslandPic('dream_crate', height: 72)),
                    Positioned(left: 44, top: 44, child: PointingHand()),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  // ------------------------------------------------- what the town makes

  /// Each building's number floats up this far apart at the soonest.
  static const int earnEveryMs = 2600;

  /// And two buildings' this far.
  static const int earnApartMs = 650;

  /// Every so many the light flies to the counter.
  static const int earnFlies = 6;

  final _earned = <String, (int, double)>{};
  int _earnMs = 0;
  int _earnPops = 0;

  /// What works by itself still shows what it makes (2.0): small numbers
  /// in the colour of the goods, one building after the other.
  @visibleForTesting
  void earnings(GameState g, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if ((ms - _earnMs).abs() < earnApartMs || _pops.length >= 6) return;
    if (home.selected != null) return;
    final rates = Engine.stationRates(g, now);
    (String, double, Color, WorldPoint, String)? next;
    var since = ms;
    void look(String id, bool works, double rate, Color color, String goods) {
      final p = town.scene.byId(id)?.pos;
      if (!works || rate <= 0 || p == null) return;
      final (at, _) = _earned.putIfAbsent(id, () => (ms, g.totalEarned));
      if (ms - at < earnEveryMs || at >= since) return;
      since = at;
      next = (id, rate, color, p, goods);
    }

    look(
      'well',
      g.well.keeper,
      rates.well,
      const Color(0xFFB8E8FF),
      Goods.moon,
    );
    for (var i = 0; i < g.looms.length && i < rates.looms.length; i++) {
      look(
        'loom_$i',
        g.looms[i].hasHelper,
        rates.looms[i],
        const Color(0xFFE3C8FF),
        Goods.dream,
      );
    }
    look('post', g.post.keeper, rates.post, Palette.moonGold, Goods.light);
    final n = next;
    if (n == null) return;
    final (at, had) = _earned[n.$1]!;
    // Back after a break: from now on.
    final secs = math.min(ms - at, 4 * earnEveryMs) / 1000;
    _earned[n.$1] = (ms, g.totalEarned);
    _earnMs = ms;
    final post = n.$1 == 'post';
    final got = post ? g.totalEarned - had : n.$2 * secs;
    if (got <= 0) return;
    final flies = post && ++_earnPops % earnFlies == 0;
    final amount = post
        ? Economy.format(got, g)
        : got < 10
        ? formatRate(got)
        : formatNumber(got);
    final text = '+$amount';
    pop(
      text,
      WorldPoint(n.$4.x, n.$4.z, 1.9),
      color: n.$3,
      goods: n.$5,
      toCounter: flies,
    );
  }

  double _panned = 0;
  Offset _seenAt = Offset.zero;

  /// Left alone far from the square, the view goes back by itself.
  static const double idleSeconds = 20;

  void _easeBack(DateTime now) {
    final s = now.millisecondsSinceEpoch / 1000;
    final at = home.camera.toScreen(home.camera.home);
    if ((at - _seenAt).distance > 1 || home.selected != null || _hold != null) {
      _seenAt = at;
      _panned = s;
      return;
    }
    if (s - _panned < idleSeconds || !CenterButton.lost(home)) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    _panned = s;
    home.flyTo(
      home.camera.home,
      zoom: 1,
      duration: const Duration(milliseconds: 1400),
    );
  }

  /// Someone just started (1.8): the card makes way, the camera leans in,
  /// they jump for joy, and it says what that means.
  void hired(String crew, String building) {
    final who = town.scene.crew.where((m) => m.id == crew).firstOrNull;
    final s = town.scene.byId(building);
    if (who == null || s == null) return;
    who.cheer();
    home.select(null);
    pop(
      'Works by itself now!',
      WorldPoint(s.pos.x, s.pos.z, 2.3),
      color: const Color(0xFFB8F5C8),
      big: true,
    );
    _view?.sparks(
      WorldPoint(who.pos.x, who.pos.z, 0.7),
      count: 40,
      color: const Color(0xFF8FE3B0),
      cap: budget.particleCap,
      speed: 340,
    );
    if (!home.animate || home.camera.zoom > 1.3) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    final zoom = home.camera.zoom;
    home.flyTo(
      who.pos,
      zoom: math.min(1.5, zoom * 1.3),
      duration: const Duration(milliseconds: 500),
    );
    _showTimers.add(
      Timer(const Duration(milliseconds: 2400), () {
        if (mounted && home.selected == null) {
          home.flyTo(home.camera.home, zoom: 1);
        }
      }),
    );
  }

  /// A district just opened: roll the mist back, fly there, cheer.
  void _reveal(DistrictId d) {
    final main = Districts.byId(d).stations.firstOrNull;
    if (main != null) _revealed.add(main.name);
    final c = TownMap.centreOf(d);
    home.select(null);
    home.flyTo(c, zoom: 1.0, duration: const Duration(milliseconds: 1400));
    final name = Districts.byId(d).name;
    _view?.sparks(
      WorldPoint(c.x, c.z, 1.2),
      count: 40,
      color: Palette.moonGold,
      cap: budget.particleCap,
      speed: 380,
    );
    _say('district-revealed', tr('{0} is open!', [name]));
    pop(tr('{0}!', [name]), WorldPoint(c.x, c.z, 2.4), big: true);
  }

  /// Goods hopping from one place to the next, when a hand cycle ends.
  void _fly(String goods, WorldPoint a, WorldPoint b, {double seconds = 0.5}) {
    if (!home.animate) return;
    town.scene.flights.add(
      GoodsFlight(goods, WorldPoint(a.x, a.z, 0.7), b, seconds: seconds),
    );
  }

  /// What floats over the town right now (tests).
  Iterable<String> get popTexts => _pops.map((p) => p.text);

  /// Floats [text] up from [at]. One at a time over each place: a new one
  /// takes the old one's room, so they never pile up unreadably (1.8).
  void pop(
    String text,
    WorldPoint at, {
    Color color = Palette.windowGlow,
    bool big = false,
    bool toCounter = false,
    String? goods,
  }) {
    // Big news keeps its place a moment: "Level up!" doesn't hide "x2".
    if (!big &&
        _pops.any(
          (p) => p.big && _now - p.born < 1.2 && p.at.distanceTo(at) < 0.9,
        )) {
      return;
    }
    _pops
      ..removeWhere((p) => p.at.distanceTo(at) < 0.9)
      ..add(
        _Pop(
          text,
          at,
          color,
          _now,
          big: big,
          toCounter: toCounter,
          goods: goods,
        ),
      );
    if (_pops.length > 12) _pops.removeAt(0);
    _runFx();
  }

  // ---------------------------------------------------------------- taps

  /// The screen point of map sprite [id] (tests and Luma).
  Offset? screenOf(String id) {
    final s = town.scene.byId(id);
    if (s == null) return null;
    return home.camera.toScreen(WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45));
  }

  /// The screen point (in this widget) of map sprite [id]'s upgrade
  /// badge, if it has one and its art is loaded (tests and Luma).
  Offset? badgeOf(String id) {
    final s = town.scene.byId(id);
    if (s == null || s.fx?.badge != true || s.fx!.chip || s.silhouette) {
      return null;
    }
    return StationFxLayout.badge(_screenRect(s), home.camera.toScreen(s.pos));
  }

  /// Sprite [s]'s box on screen; before its art arrives, a box of about
  /// a building's size over its ground point.
  Rect _screenRect(WorldSprite s) {
    final at = home.camera.toScreen(s.pos);
    final f = _bank?.frame(s.nameAt(0));
    if (f != null) {
      final scale = home.camera.spriteScale(f.info.ppu) * s.scale;
      return f.screenRect(at, scale);
    }
    final z = home.camera.zoom;
    return Rect.fromLTRB(
      at.dx - 60 * z,
      at.dy - 100 * z,
      at.dx + 60 * z,
      at.dy,
    );
  }

  /// The buildings with a price tag (2.0): the one tapped last, and the
  /// one worth buying now. While Luma teaches, whatever has an arrow.
  List<TownChip> chips(GameState g) {
    final now = ref.read(gameProvider.notifier).now;
    final learning = Calm.learning(g);
    final out = <TownChip>[];
    final first = g.tutorialStep == GameState.tutorialHire
        ? ChipOffer.firstHire(g)?.spriteId
        : null;
    for (final s in town.scene.sprites) {
      final fx = s.fx;
      if (fx == null) continue;
      fx.chip = false;
      final wanted =
          s.id == home.focus ||
          s.id == first ||
          fx.best ||
          learning && fx.badge && !fx.dot;
      if (!wanted || s.silhouette) continue;
      final r = StationRef.fromSprite(s.id);
      final offer = r == null ? null : ChipOffer.of(g, r, now);
      if (offer == null) continue;
      fx.chip = true;
      out.add((
        at: r!,
        pos: s.pos,
        offer: offer,
        hand: fx.best && town.scene.hands,
      ));
    }
    // The one the finger chose keeps its place under the building.
    int turn(TownChip t) => t.at.spriteId == home.focus ? 0 : 1;
    return out..sort((a, b) => turn(a) - turn(b));
  }

  /// An arrow's tap: its price tag comes out, or its card where there is
  /// none.
  void _badgeTap(String id) {
    final r = StationRef.fromSprite(id);
    final c = ref.read(gameProvider.notifier);
    if (r != null && ChipOffer.of(c.game, r, c.now) != null) {
      c.softTap();
      return home.focusOn(id);
    }
    openCard(id);
  }

  /// A badge under [p] of a station whose art isn't loaded.
  WorldSprite? _badgeNear(Offset p) {
    for (final s in town.scene.sprites) {
      if (s.fx?.badge != true || s.fx!.chip) continue;
      if (!s.tappable || s.silhouette) continue;
      if (_bank?.frame(s.nameAt(0)) != null) continue;
      final b = StationFxLayout.badge(
        _screenRect(s),
        home.camera.toScreen(s.pos),
      );
      if ((b - p).distance <= StationFxLayout.badgeHitRadius) return s;
    }
    return null;
  }

  /// A venue's tap (1.8): build it, start its show, take what it earned.
  void tapVenue(VenueDef venue, {bool sheet = false}) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final d = VenueRules.face(g, venue);
    final v = g.venues.venue(d.id);
    final at = TownMap.venues[d.id]!;
    if (d.kind != VenueKind.show) return _tapPlace(d, sheet: sheet);
    if (VenueRules.ready(g, d, c.now)) {
      final before = g.dreamlight;
      if (!c.collectShow(d)) return;
      final after = ref.read(gameProvider).game!;
      pop(
        tr('Bravo! +{0} dreamlight', [
          Economy.format(after.dreamlight - before, after),
        ]),
        WorldPoint(at.x, at.z, 2.6),
        color: Palette.moonGold,
        big: true,
        toCounter: true,
      );
      _view?.sparks(
        at,
        count: 40,
        color: Palette.moonGold,
        cap: budget.particleCap,
        speed: 340,
      );
      return;
    }
    if (v.level > 0 && !v.playing && !sheet && v.level < d.shows[1].level) {
      // Only one show yet: nothing to choose, the curtain opens.
      if (c.startShow(d, 0)) {
        pop(
          d.id == Venues.planes.id ? 'Off it flies!' : 'Curtain up!',
          WorldPoint(at.x, at.z, 2.6),
          big: true,
        );
      }
      return;
    }
    if (v.playing && !sheet) {
      pop(
        tr('{0}: {1} left', [
          tr(d.shows[v.show.clamp(0, d.shows.length - 1)].name),
          formatDuration(VenueRules.left(g, d, c.now)),
        ]),
        WorldPoint(at.x, at.z, 2.6),
      );
      return;
    }
    unawaited(VenueSheet.open(context, d));
  }

  /// The fountain, the bakery and the bandstand: one tap takes what is
  /// ready; else, or from the badge, the card opens.
  void _tapPlace(VenueDef d, {required bool sheet}) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final v = g.venues.venue(d.id);
    final at = TownMap.venues[d.id]!;
    final top = WorldPoint(at.x, at.z, 2.2);
    if (v.level > 0 && !sheet) {
      final chest =
          d.id == Venues.fountain.id && Engine.chestStatus(g, c.now).available;
      if (VenueRules.ready(g, d, c.now) && c.collectShow(d)) {
        final after = ref.read(gameProvider).game!;
        final light = Economy.format(after.dreamlight - g.dreamlight, after);
        pop(
          switch (d.kind) {
            VenueKind.treat => 'Fresh buns! Everyone hurries',
            VenueKind.stars => 'A gem on the hook! +1 gem',
            VenueKind.shards => d.thanks ?? 'Good as new! +1 shard',
            _ => tr(d.thanks ?? 'Wish granted! +{0} dreamlight', [light]),
          },
          top,
          color: Palette.moonGold,
          big: true,
          toCounter: after.dreamlight > g.dreamlight,
        );
        _view?.sparks(
          at,
          count: 40,
          color: Palette.moonGold,
          cap: budget.particleCap,
          speed: 340,
        );
        if (d.kind == VenueKind.treat) {
          // Everyone gets one, and jumps for joy.
          for (final m in town.scene.crew) {
            m.cheer();
            _view?.sparks(
              WorldPoint(m.pos.x, m.pos.z, 0.6),
              count: 5,
              color: const Color(0xFFFFC880),
              cap: budget.particleCap,
            );
          }
        }
        if (!chest) return;
      }
      if (chest) {
        unawaited(ChestDialog.open(context, c.now));
        return;
      }
      if (d.icon == Venues.bandstand.icon || d.kind == VenueKind.tea) {
        // They dance to it.
        for (final m in town.scene.crew) {
          m.cheer();
        }
      }
    }
    unawaited(VenueSheet.open(context, d));
  }

  /// Someone at work is tapped: a hop, and their building hurries (1.9).
  /// Who works outside the flow shows their building's card.
  void cheer(String crew) {
    final who = town.scene.crew.where((m) => m.id == crew).firstOrNull;
    if (who == null) return;
    who.cheer();
    final id = TownMap.workplace(crew);
    if (id == null) {
      openCard(crew);
      return;
    }
    if (!_catchMote(id)) tapBoost(id, WorldPoint(who.pos.x, who.pos.z, 1.6));
  }

  /// Hurries building [id] a little; the words go up at [at]. Too fast a
  /// tap only bounces it.
  void tapBoost(String id, WorldPoint at) {
    final c = ref.read(gameProvider.notifier);
    if (!c.tapBoost(id)) return c.softTap();
    town.scene.crew
        .where((m) => TownMap.workplace(m.id) == id)
        .firstOrNull
        ?.cheer();
    final n = TapRules.stack(c.game, id, c.now.millisecondsSinceEpoch);
    pop(
      n == Taps.most ? tr('+{0}%, top speed!', [n * 10]) : '+10%',
      at,
      color: Palette.moonGold,
      big: n == Taps.most,
    );
    _view?.sparks(
      WorldPoint(at.x, at.z, 0.6),
      count: n == Taps.most ? 18 : 8,
      color: Palette.moonGold,
      cap: budget.particleCap,
    );
  }

  /// Takes the dream mote if it floats over [id].
  bool _catchMote(String id) {
    final c = ref.read(gameProvider.notifier);
    final before = c.game;
    final light = TapRules.moteIsLight(before)
        ? TapRules.moteLight(before, c.now)
        : 0.0;
    if (before.venues.mote != id || !c.catchMote()) return false;
    final at = town.scene.byId(id)?.pos ?? TownMap.home;
    pop(
      light > 0
          ? tr('+{0} dreamlight', [Economy.format(light, before)])
          : tr('Dream mote! x{0} for {1} s', [
              Taps.moteMultiplier.round(),
              Taps.moteSeconds.round(),
            ]),
      WorldPoint(at.x, at.z, 1.9),
      big: true,
      toCounter: light > 0,
      color: light > 0 ? Palette.moonGold : const Color(0xFFD8C6FF),
    );
    _view?.sparks(
      at,
      count: 36,
      color: const Color(0xFFC7AAFF),
      cap: budget.particleCap,
      speed: 320,
    );
    return true;
  }

  void _catchDrop(int slot) {
    final c = ref.read(gameProvider.notifier);
    final before = ref.read(gameProvider).game!;
    final gold = VenueRules.golden(before, slot);
    if (!c.catchDrop(slot)) return;
    final g = ref.read(gameProvider).game!;
    final at = TownMap.drops[slot];
    pop(
      tr('+{0} dreamlight', [
        Economy.format(g.dreamlight - before.dreamlight, g),
      ]),
      WorldPoint(at.x, at.z, at.y + 0.6),
      color: Palette.moonGold,
      big: gold,
      toCounter: true,
    );
    _view?.sparks(
      at,
      count: gold ? 44 : 14,
      color: gold ? Palette.moonGold : const Color(0xFFD8C6FF),
      cap: budget.particleCap,
      speed: gold ? 340 : 200,
    );
  }

  /// Takes the player to the mission [g] is on.
  void showGoal(GoalView goal) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final d = goal.def;
    final id = GoalRules.place(g);
    switch (d.kind) {
      case GoalKind.unlock when !Roster.byId.containsKey(d.id):
        final u = Unlocks.byId[d.id]!;
        return _showLocked(u);
      case GoalKind.drops:
        home.flyTo(home.camera.home, zoom: 1);
        town.showHand();
        for (var i = 0; i < TownMap.drops.length; i++) {
          _view?.poke('drop_$i', count: 10);
        }
        return;
      default:
        break;
    }
    if (id == null) return c.setTab(HomeTabs.upgrades);
    if (goPlot(id)) return;
    town.showHand();
    if (id.startsWith('venue_')) {
      final v = Venues.byId[id.substring(6)]!;
      home.flyTo(TownMap.venues[v.id]!, zoom: 1.15);
      _view?.poke(id, count: 18);
      if (d.kind == GoalKind.venue) unawaited(VenueSheet.open(context, v));
      return;
    }
    final r = StationRef.fromSprite(id)!;
    if (d.kind == GoalKind.cheer) {
      final who = town.scene.crew.where((m) => m.point).firstOrNull;
      if (who == null) return showStation(r);
      return home.flyTo(who.pos, zoom: math.max(1.15, home.camera.zoom));
    }
    goTo(r);
  }

  /// Flies to a building that doesn't stand yet and opens its plan.
  /// Returns whether [id] is one.
  bool goPlot(String id) {
    final g = ref.read(gameProvider).game!;
    if (!Roster.byId.containsKey(id) || GrowthRules.isBuilt(g, id)) {
      return false;
    }
    home
      ..select(null)
      ..flyTo(TownMap.sitePoint(id), zoom: math.max(1.05, home.camera.zoom));
    unawaited(BuildSheet.open(context, id));
    return true;
  }

  /// Go: flies to [r] and opens its card. What isn't there yet shows the
  /// place that brings it, and what is needed.
  void goTo(StationRef r) {
    if (goPlot(r.spriteId)) return;
    if (Landmarks.byId[r.landmark] case final d?) {
      home.flyTo(TownMap.landmarks[d.id]!, zoom: 1.15);
      _view?.poke(r.spriteId, count: 18);
      unawaited(LandmarkSheet.open(context, d));
      return;
    }
    if (r.venue.isNotEmpty) {
      home.flyTo(TownMap.venues[r.venue]!, zoom: 1.15);
      _view?.poke(r.spriteId, count: 18);
      unawaited(VenueSheet.open(context, Venues.byId[r.venue]!));
      return;
    }
    final g = ref.read(gameProvider).game!;
    final lock = Unlocks.schedule
        .where(
          (u) =>
              !UnlockRules.isOpen(g, u.id) &&
              (r.board
                  ? u.id == 'board'
                  : u.station == r.station && r.station != StationId.looms),
        )
        .firstOrNull;
    if (lock != null) return _showLocked(lock);
    town.showHand();
    _open(r);
    _view?.poke(r.spriteId, count: 18);
  }

  void _showLocked(UnlockDef u) {
    final g = ref.read(gameProvider).game!;
    home
      ..select(null)
      ..flyTo(
        u.district != null
            ? TownMap.centreOf(u.district!)
            : TownMap.stationPoint(u.station ?? StationId.market),
        zoom: 0.9,
      );
    final next = Engine.nextUnlock(g);
    _say(
      'locked-info',
      next?.def.id == u.id ? nextUnlockText(g, next!) : tr(u.title),
      answer: true,
    );
  }

  /// Luma sits right where the well-keeper passes: a tap that hits [id],
  /// Luma, but is nearer to someone at work is meant for them. While the
  /// mission is to cheer, anyone within reach of the finger is.
  CrewMember? _besideLuma(String id, Offset p) {
    if (id != 'luma') return null;
    final luma = town.scene.byId(id);
    final who = crewAt(town.scene, home.camera, p);
    if (luma == null || who == null) return null;
    double away(WorldPoint at) =>
        (home.camera.toScreen(WorldPoint(at.x, at.z, at.y + 0.45)) - p)
            .distance;
    final goal = GoalRules.current(ref.read(gameProvider).game!);
    final asked = goal?.def.kind == GoalKind.cheer && !goal!.done;
    return asked || away(who.pos) < away(luma.pos) ? who : null;
  }

  /// Widget tests with pictures that never come: nobody waits for them.
  static bool debugArrived = false;

  /// Luma waits this long for the next picture: one that hangs must not
  /// keep the tutorial from starting. While they still come in, on a slow
  /// phone, she goes on waiting (QA, 2.0: she spoke over the loading card).
  static const arriveLimit = Duration(seconds: 20);

  bool _arrived = false;
  DateTime? _arrivingSince;
  double _arrivingShare = -1;

  /// Nothing came for so long that the loading card gives way to Luma.
  final _gaveUp = ValueNotifier(false);

  /// The town's first pictures are still on their way (its loading card is
  /// up). Once they are here it never says so again.
  bool get arriving {
    if (_arrived || debugArrived) return false;
    // "The town pictures could not load" and its Retry: there is no town to
    // talk about, and her lesson would lie over the button.
    if (_loadFailed) return true;
    final now = ref.read(gameProvider.notifier).now;
    final share = _bank?.share(town.scene.spriteNames) ?? 0;
    if (share > _arrivingShare) {
      _arrivingShare = share;
      _arrivingSince = now;
    }
    // Nothing loads while the player is in another app.
    if (WidgetsBinding.instance.lifecycleState
        case AppLifecycleState.hidden || AppLifecycleState.paused) {
      _arrivingSince = null;
      return true;
    }
    final since = _arrivingSince ??= now;
    final stuck = now.difference(since).abs() >= arriveLimit;
    _arrived = share >= 1 || stuck;
    if (stuck && share < 1) _gaveUp.value = true;
    return !_arrived;
  }

  void _onTap(WorldHit hit) {
    switch (hit) {
      case BadgeHit(:final sprite):
        _badgeTap(sprite.id);
      case CrewHit(:final member, :final screen):
        // A moment that won't wait, and the badges, go first; Luma, a
        // little star or a companion beside them can wait.
        final near = _nearest(screen);
        if (near != null && TownScene.momentSeq(near.id) != null) {
          return tapSprite(near.id);
        }
        final badge = _badgeNear(screen);
        if (badge != null) {
          _badgeTap(badge.id);
          return;
        }
        cheer(member.id);
      case SpriteHit(:final sprite, :final screen):
        final who = _besideLuma(sprite.id, screen);
        if (who != null) return cheer(who.id);
        tapSprite(sprite.id);
      case MistHit(:final zone):
        _mistInfo(zone);
      case GroundHit(:final screen):
        final near = _nearest(screen);
        // As on the drawn map: something alive first, then a badge.
        final badge = near != null && near.fx == null
            ? null
            : _badgeNear(screen);
        if (badge != null) {
          _badgeTap(badge.id);
          return;
        }
        if (near != null) {
          near.squashAt = _view?.time;
          tapSprite(near.id);
          return;
        }
        _groundTap(screen);
    }
  }

  DateTime _lastGround = DateTime.fromMillisecondsSinceEpoch(0);
  Offset _lastGroundAt = Offset.zero;

  /// Empty ground: closes the open card (the tap-outside rule), and two
  /// quick taps zoom in there, or back out (1.5). Station taps never wait
  /// for a second tap.
  void _groundTap(Offset p) {
    final now = DateTime.now();
    final double =
        now.difference(_lastGround) < const Duration(milliseconds: 320) &&
        (p - _lastGroundAt).distance < 40;
    _lastGround = now;
    _lastGroundAt = p;
    if (home.selected != null) {
      home.select(null);
      return;
    }
    if (!double) return home.focusOn(null);
    _lastGround = DateTime.fromMillisecondsSinceEpoch(0);
    final z = home.camera.zoom;
    home.flyTo(
      home.camera.toWorld(p),
      zoom: z < 1.5 ? 1.8 : 1,
      duration: const Duration(milliseconds: 300),
    );
  }

  // ---------------------------------------------------------------- hold

  Timer? _hold;
  Timer? _pillTimer;

  /// The station whose "Open card" button shows after a hold.
  StationRef? _pill;

  /// Whether another tap on [r] would start or queue something.
  static bool canRepeat(StationRef r, GameState g) {
    bool room(bool running, int queued) =>
        !running || queued < StationState.maxQueue;
    switch (r.station) {
      case StationId.well:
        return !g.well.keeper && room(g.well.running, g.well.queued);
      case StationId.looms:
        final l = g.looms[r.loom];
        if (!l.owned || l.hasHelper) return false;
        final wet = g.well.stock > 0 || g.well.running || g.well.queued > 0;
        return wet && room(l.running, l.queued);
      case StationId.post:
        return !g.post.keeper &&
            Pipeline.postOpen(g) &&
            g.porch > 0 &&
            room(g.post.running, g.post.queued);
      default:
        return false;
    }
  }

  /// Whether [r] is worked by hand, so a hold repeats its tap.
  static bool handWorked(StationRef r, GameState g) => switch (r.station) {
    StationId.well => !g.well.keeper,
    StationId.looms => g.looms[r.loom].owned && !g.looms[r.loom].hasHelper,
    StationId.post => Pipeline.postOpen(g) && !g.post.keeper,
    _ => false,
  };

  /// Press and hold (1.5): a hand-worked station keeps being tapped while
  /// it has inputs, and a small button offers its card. Any other station
  /// opens its card at once.
  void _holdOn(String id) {
    final g = ref.read(gameProvider).game!;
    final r = StationRef.fromSprite(id);
    if (r == null || !handWorked(r, g)) {
      openCard(id);
      return;
    }
    _holdEnd();
    void again() {
      final now = ref.read(gameProvider).game!;
      if (!handWorked(r, now)) return _holdEnd();
      if (!canRepeat(r, now)) return;
      final s = town.scene.byId(id);
      s?.squashAt = _view?.time;
      _act(r, now, s?.pos ?? TownMap.home);
    }

    again();
    _hold = Timer.periodic(const Duration(milliseconds: 250), (_) => again());
    _pillTimer?.cancel();
    setState(() => _pill = r);
  }

  void _holdEnd() {
    _hold?.cancel();
    _hold = null;
    if (_pill == null) return;
    _pillTimer?.cancel();
    _pillTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pill = null);
    });
  }

  Widget _openCardPill(StationRef r) => ListenableBuilder(
    listenable: home.camera,
    builder: (context, _) {
      final at = screenOf(r.spriteId) ?? Offset.zero;
      final w = MediaQuery.sizeOf(context).width;
      return Stack(
        children: [
          Positioned(
            left: (at.dx - 66).clamp(8.0, math.max(8.0, w - 140)),
            top: math.max(150, at.dy - 130),
            child: PopButton(
              key: const Key('hold-open-card'),
              onPressed: () {
                _hold?.cancel();
                _pillTimer?.cancel();
                setState(() => _pill = null);
                _open(r);
              },
              child: const Txt('Open card'),
            ),
          ),
        ],
      );
    },
  );

  void _onLongPress(WorldHit hit) {
    switch (hit) {
      case BadgeHit(:final sprite):
        openCard(sprite.id);
      case CrewHit(:final member):
        cheer(member.id);
      case SpriteHit(:final sprite):
        _holdOn(sprite.id);
      case GroundHit(:final screen):
        final near = _nearest(screen);
        if (near != null) _holdOn(near.id);
      case MistHit():
        break;
    }
  }

  /// Glides to [r]'s building and makes it hop ("Show on map").
  /// Flies to a building by its map sprite and makes it twinkle.
  void showPlace(String id) {
    final s = town.scene.byId(id);
    if (s == null) return;
    home.select(null);
    home.flyTo(s.pos, zoom: math.max(1.15, home.camera.zoom));
    _view?.poke(id, count: 24);
  }

  void showStation(StationRef r) {
    final p = r.landmark.isNotEmpty
        ? TownMap.landmarks[r.landmark]!
        : r.venue.isNotEmpty
        ? TownMap.venues[r.venue]!
        : r.board
        ? TownMap.board
        : r.station == StationId.looms
        ? TownMap.loomPlots[r.loom]
        : TownMap.stationPoint(r.station);
    home.select(null);
    home.flyTo(p, zoom: math.max(1.15, home.camera.zoom));
    _view?.poke(r.spriteId, count: 18);
    pop(
      buildingName(ref.read(gameProvider).game!, r.spriteId),
      WorldPoint(p.x, p.z, 1.7),
      big: true,
    );
  }

  /// Opens the card of the station drawn as map sprite [id] (its upgrade
  /// badge, a long press). Returns whether there was one.
  bool openCard(String id) {
    if (_openPlot(id)) return true;
    if (Landmarks.of(id) case final d?) {
      unawaited(LandmarkSheet.open(context, d));
      return true;
    }
    if (id.startsWith('venue_')) {
      tapVenue(Venues.byId[id.substring(6)]!, sheet: true);
      return true;
    }

    if (id.startsWith('hire_')) return openCard(id.substring(5));
    final r = id.startsWith('keeper_')
        ? StationRef(
            StationId.values.firstWhere(
              (x) => x.name == id.substring(7),
              orElse: () => StationId.well,
            ),
          )
        : StationRef.fromSprite(id);
    if (r == null) return false;
    _open(r);
    return true;
  }

  /// A landmark: its present if one waits, else its card.
  void _tapLandmark(GrandWorkDef d) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final at = TownMap.landmarks[d.id]!;
    if (!LandmarkRules.presentReady(g, d, c.now) || !c.takePresent(d)) {
      return unawaited(LandmarkSheet.open(context, d));
    }
    final after = ref.read(gameProvider).game!;
    final light = after.dreamlight - g.dreamlight;
    pop(
      light > 0
          ? tr('A present! +{0} dreamlight', [Economy.format(light, after)])
          : after.stars > g.stars
          ? tr('A present! +{0}', [gemWords(after.stars - g.stars)])
          : after.shards > g.shards
          ? tr('A present! +{0} shards', [after.shards - g.shards])
          : d.present == LandmarkPresent.rare
          ? tr('A present! A rare dream comes sooner')
          : tr('A present! New helper cards'),
      WorldPoint(at.x, at.z, 2.6),
      color: Palette.moonGold,
      big: true,
      toCounter: light > 0,
    );
    _view?.sparks(
      at,
      count: 40,
      color: Palette.moonGold,
      cap: budget.particleCap,
      speed: 340,
    );
  }

  /// A plot, a building to come or builders at work: their plan opens.
  bool _openPlot(String id) {
    final g = ref.read(gameProvider).game!;
    final site = TownScene.siteOf(id) ?? id;
    final known =
        GrowthRules.jobAt(g, site) != null && site != id ||
        Roster.byId.containsKey(site) && !GrowthRules.isBuilt(g, site);
    if (!known) return false;
    unawaited(BuildSheet.open(context, site));
    return true;
  }

  /// A tappable sprite near [p] whose art isn't loaded (slow phones):
  /// stations stay usable before their pictures arrive.
  WorldSprite? _nearest(Offset p) {
    WorldSprite? best;
    var bestD = 44.0 * home.camera.zoom;
    for (final s in town.scene.sprites) {
      if (!s.tappable) continue;
      if (_bank?.frame(s.nameAt(0)) != null) continue;
      final at = home.camera.toScreen(
        WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45),
      );
      // A little star never takes a tap meant for what it floats by.
      final d = (at - p).distance * (s.id.startsWith('drop_') ? 3 : 1);
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  void _mistInfo(MistZone zone) {
    final g = ref.read(gameProvider).game!;
    final d = DistrictId.values.firstWhere((d) => d.name == zone.id);
    final main = Districts.byId(d).stations.firstOrNull;
    if (g.tutorialStep >= GameState.tutorialDone &&
        main != null &&
        _openPlot(main.name)) {
      return;
    }
    final view = Engine.districts(g).firstWhere((v) => v.def.id == d);
    final p = view.progress;
    _say(
      'mist-info',
      tr('{0}: {1}', [zone.title, p?.text ?? 'opening soon']),
      answer: true,
    );
  }

  /// Does what tapping map sprite [id] does.
  void tapSprite(String id) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final s = town.scene.byId(id);
    final at = s?.pos ?? TownMap.home;
    final seq = TownScene.momentSeq(id);
    if (seq != null) return _tapMoment(seq, at);
    if (_openPlot(id)) return;
    if (Landmarks.of(id) case final d?) return _tapLandmark(d);
    if (id.startsWith('drop_')) return _catchDrop(int.parse(id.substring(5)));
    if (id.startsWith('keeper_')) return cheer(id);
    if (id.startsWith('lawn_')) {
      unawaited(WeekSheet.open(context));
      return;
    }
    if (id.startsWith('venue_')) {
      return tapVenue(Venues.byId[id.substring(6)]!);
    }
    if (id.startsWith('hire_')) {
      openCard(id.substring(5));
      return;
    }
    if (id.startsWith('sign_')) {
      final zone = town.scene.mists.where((m) => 'sign_${m.id}' == id);
      if (zone.isNotEmpty) _mistInfo(zone.first);
      return;
    }
    switch (id) {
      case 'luma':
        pop('Hi!', WorldPoint(at.x, at.z, at.y + 0.8));
        unawaited(AskLumaSheet.open(context));
        return;
      case 'watchtower':
        unawaited(openTownMinigame(context, ref, 'nightmare_run'));
        return;
      case 'lab':
        unawaited(openTownMinigame(context, ref, 'bottle'));
        return;
      case 'nook':
        unawaited(openTownNook(context, ref));
        return;
      case 'bottle':
        c.readBottle();
        unawaited(BottleLetter.open(context));
        return;
      case 'cove':
        // The pier leads to the map once someone has sailed from it.
        unawaited(
          g.islands.visited.isEmpty
              ? CoveSheet.open(context)
              : WorldMapPage.open(context),
        );
        return;
    }
    final r = StationRef.fromSprite(id);
    if (r == null || _catchMote(id)) return;
    // Someone at work: the tap hurries them, and the price tag comes out.
    final tag = ChipOffer.of(g, r, c.now) != null;
    if (tag) home.focusOn(id);
    if (TapRules.isWorking(g, id)) {
      tapBoost(id, WorldPoint(at.x, at.z, 1.5));
      if (!tag) _open(r);
      return;
    }
    // Worked by hand, a tap does its job; once someone works there (or it
    // has no job), a tap opens its card (1.8).
    if (_act(r, g, at)) return;
    // Its price tag is out; the card has nothing to add to a tap (2.0).
    tag ? c.softTap() : _open(r);
  }

  /// Whether a tap on [r] has a job of its own.
  static bool hasJob(StationRef r) => switch (r.station) {
    StationId.well || StationId.looms || StationId.post => true,
    StationId.works => true,
    _ => false,
  };

  /// The station's own tap: draw, spin, send, run. Returns false when
  /// the station has no job of its own (its card opens instead).
  ///
  /// Every pop names what it is about (1.4): the gains themselves float
  /// up when a cycle ends (see [_gainPops]).
  bool _act(StationRef r, GameState g, WorldPoint at) {
    final c = ref.read(gameProvider.notifier);
    final lift = WorldPoint(at.x, at.z, 1.3);
    switch (r.station) {
      case StationId.well:
        if (g.well.keeper) return false;
        final before = c.game;
        c.tapWell();
        final after = c.game;
        if (identical(before, after)) {
          if (g.well.queued >= StationState.maxQueue) {
            pop('Moonlight queue full', lift, color: Palette.textDim);
          } else {
            pop('Bucket full of moonlight', lift, color: Palette.textDim);
          }
        } else if (after.well.queued > g.well.queued) {
          pop(tr('Queued moonlight {0}/3', [after.well.queued]), lift);
        } else {
          _view?.sparks(
            WorldPoint(at.x, at.z, 0.4),
            count: 18,
            color: const Color(0xFF8FD8FF),
            cap: budget.particleCap,
          );
        }
      case StationId.looms:
        final l = g.looms[r.loom];
        // An empty plot has no job yet: its card (Build) opens.
        if (!l.owned) return false;
        // Someone works here: its card opens.
        if (l.hasHelper) return false;
        final color = Color(Engine.loomDef(g, r.loom).color);
        final before = c.game;
        c.tapLoom(r.loom);
        final after = c.game;
        if (identical(before, after)) {
          if (l.queued >= StationState.maxQueue) {
            pop('Dream queue full', lift, color: Palette.textDim);
          } else if (g.well.stock <= 0) {
            pop('Needs moonlight', lift, color: Palette.textDim);
          }
        } else if (after.looms[r.loom].queued > l.queued) {
          pop(tr('Queued dream {0}/3', [after.looms[r.loom].queued]), lift);
        } else {
          _view?.sparks(at, count: 14, color: color, cap: budget.particleCap);
        }
      case StationId.post:
        if (!Pipeline.postOpen(g)) return true;
        if (g.post.keeper) return false;
        final before = c.game;
        c.tapPost();
        final after = c.game;
        if (identical(before, after)) {
          if (g.post.queued >= StationState.maxQueue) {
            pop('Delivery queue full', lift, color: Palette.textDim);
          } else if (g.porch <= 0) {
            pop('No dreams to deliver', lift, color: Palette.textDim);
          }
        } else if (after.post.queued > g.post.queued) {
          pop(tr('Queued delivery {0}/3', [after.post.queued]), lift);
        } else {
          _view?.sparks(
            at,
            count: 16,
            color: Palette.moonGold,
            cap: budget.particleCap,
            speed: 300,
          );
        }
      case StationId.works:
        final before = c.game;
        c.runLine();
        if (!identical(before, c.game)) pop('Line running: polish', lift);
      default:
        return false;
    }
    return true;
  }

  void _open(StationRef r) {
    home.select(r);
    final s = town.scene.byId(r.spriteId);
    if (s != null) home.showAbovePanel(s.pos);
  }

  void _tapMoment(int seq, WorldPoint at) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final m = Engine.moments(g, c.now).where((m) => m.seq == seq).firstOrNull;
    if (m == null) return;
    if (m.kind == MomentKind.merchant) {
      unawaited(_merchant(m));
      return;
    }
    final before = g.dreamlight;
    c.tapMoment(seq);
    final after = ref.read(gameProvider).game!;
    final gain = after.dreamlight - before;
    _view?.sparks(
      at,
      count: 22,
      color: Palette.moonGold,
      cap: budget.particleCap,
      speed: 320,
    );
    final word = switch (m.kind) {
      MomentKind.fallingStar => 'Caught!',
      MomentKind.sleepwalker => 'Home safe!',
      MomentKind.jammedLoom => 'Unjammed!',
      MomentKind.townsfolk => 'A request!',
      MomentKind.parade => 'Prize!',
      MomentKind.mist || MomentKind.nightmare => 'Shoo!',
      _ => 'Yay!',
    };
    pop(
      gain > 0
          ? tr('{0} +{1} dreamlight', [word, Economy.format(gain, after)])
          : word,
      WorldPoint(at.x, at.z, at.y + 1.0),
      big: true,
    );
  }

  Future<void> _merchant(MomentView m) async {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final yes = await showGameDialog<bool>(
      context,
      (context) => GameDialog(
        key: const Key('merchant-offer'),
        title: 'The dream merchant',
        content: Txt(
          tr('A {0} helper card for {1} dreamlight?', [
            rarityName(m.rarity).toLowerCase(),
            Economy.format(m.price, g),
          ]),
          style: baloo(15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Txt('No, thanks'),
          ),
          FilledButton(
            key: const Key('merchant-buy'),
            onPressed: g.dreamlight >= m.price
                ? () => Navigator.pop(context, true)
                : null,
            child: const Txt('Buy'),
          ),
        ],
      ),
    );
    if (yes == true) {
      c.tapMoment(m.seq);
    } else if (yes == false) {
      c.dismissMoment(m.seq);
    }
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    ref.listen<GameState?>(gameProvider.select((m) => m.game), (prev, next) {
      if (next != null) _sync(next);
    });
    final bank = _bank;
    final card = home.panelSize;
    // No offer comes before the tutorial is over; until then Luma's hints
    // and hands need the room.
    final offers = ref.watch(
      gameProvider.select(
        (m) => m.game!.tutorialStep >= GameState.tutorialDone,
      ),
    );
    // For a left thumb the round buttons change sides (2.0).
    final left = ref.watch(
      gameProvider.select((m) => m.game!.settings.leftHand),
    );
    // Back closes the open card: HomeScreen owns the whole Back order.
    return Stack(
      key: const Key('world-home'),
      children: [
        Positioned.fill(
          child: bank == null
              ? TownBackdrop(
                  message: _loadFailed
                      ? 'The town pictures could not load.'
                      : 'Luma is lighting the lamps…',
                  onRetry: _loadFailed ? _retry : null,
                )
              : WorldView(
                  halfRate: ref.watch(
                    gameProvider.select(
                      (m) => m.game?.settings.batterySaver ?? false,
                    ),
                  ),
                  key: home.worldKey,
                  scene: town.scene,
                  bank: bank,
                  camera: home.camera,
                  budget: budget,
                  onTap: _onTap,
                  onLongPress: _onLongPress,
                  onLongPressEnd: _holdEnd,
                  frozenTime: widget.animate ? null : 2.3,
                  semanticLabel: 'Town map',
                ),
        ),
        // Not over the Retry button: this took its taps.
        if (bank == null && !_loadFailed)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (d) {
                final near = _nearestAny(d.localPosition);
                final alive = near != null && town.scene.byId(near)?.fx == null;
                final badge = alive ? null : _badgeNear(d.localPosition);
                if (badge != null) {
                  _badgeTap(badge.id);
                  return;
                }
                final asks =
                    near != null &&
                    town.scene.byId(near)?.fx?.ready == ReadyKind.ready;
                final who = asks || alive
                    ? _besideLuma(near, d.localPosition)
                    : crewAt(town.scene, home.camera, d.localPosition);
                if (who != null) return cheer(who.id);
                near != null ? tapSprite(near) : _groundTap(d.localPosition);
              },
              onLongPressStart: (d) {
                final near = _nearestAny(d.localPosition);
                if (near != null) _holdOn(near);
              },
              onLongPressEnd: (_) => _holdEnd(),
              onLongPressCancel: _holdEnd,
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _PopPainter(
                pops: _pops,
                bank: _bank,
                camera: home.camera,
                clock: () => _now,
                repaint: Listenable.merge([_fxFrame, home.camera]),
              ),
            ),
          ),
        ),
        if (bank != null)
          Positioned.fill(
            child: EdgeArrows(home: home, town: town),
          ),
        if (offers) Positioned.fill(child: TownFolk(home: home)),
        Positioned.fill(
          child: TownBubbles(
            home: home,
            chips: chips,
            onOpen: _open,
            crowd: () sync* {
              for (final s in town.scene.sprites) {
                if (!s.tappable) continue;
                // What won't wait comes first: a nightmare, a little star.
                final brief =
                    TownScene.momentSeq(s.id) != null ||
                    s.id.startsWith('drop_');
                if (s.fx == null && !brief) continue;
                final at = home.camera.toScreen(
                  WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45),
                );
                yield at;
                if (brief) yield* [at, at];
              }
            },
            placeOf: (id) =>
                (town.scene.byId(TownScene.siteId(id)) ?? town.scene.byId(id))
                    ?.pos,
          ),
        ),
        if (bank != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: const Alignment(0, -0.1),
                child: TownLoading(
                  bank: bank,
                  names: () => town.scene.spriteNames,
                  gaveUp: _gaveUp,
                ),
              ),
            ),
          ),
        // Below the HUD chips (1.4: they had covered the tier-up line).
        if (_pill != null && card == PanelSize.closed)
          Positioned.fill(child: _openCardPill(_pill!)),
        // The active companion floats in the lower left, clear of the
        // HUD chips above and the station panel (which slides over it).
        Positioned.fill(
          child: ActiveCompanionOverlay(
            animate: widget.animate,
            alignment: left ? Alignment.bottomRight : Alignment.bottomLeft,
            padding: EdgeInsets.fromLTRB(
              12,
              FlowStrip.hud,
              12,
              132 + OfferButtons.reach + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ),
        for (final e in _crates.entries)
          Positioned.fill(child: _crate(e.key, e.value)),
        if (card == PanelSize.closed && offers)
          Positioned(
            left: left ? null : 4 + MediaQuery.paddingOf(context).left,
            right: left ? 10 + MediaQuery.paddingOf(context).right : null,
            bottom: MediaQuery.paddingOf(context).bottom + OfferButtons.reach,
            child: const BoostButton(),
          ),
        // Clear of side system bars (landscape), and not too wide on
        // tablets.
        Positioned(
          left: MediaQuery.paddingOf(context).left,
          right: MediaQuery.paddingOf(context).right,
          // The dock floats over the map's lower edge.
          bottom: MediaQuery.paddingOf(context).bottom,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              // Everything a thumb needs sits at the bottom right, just
              // above the card (1.5): Center, Games, friends.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: left
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  if (card == PanelSize.closed) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: CenterButton(home: home),
                    ),
                    if (ref.watch(
                      gameProvider.select((m) => _minigamesOpen(m.game!)),
                    ))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                        child: RoundButton(
                          key: const Key('open-minigames'),
                          label: 'Games',
                          icon: const StarJoystick(),
                          onTap: () =>
                              unawaited(openTownMinigame(context, ref)),
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 4, 10, 0),
                      child: FriendsButton(),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 4, 10, 0),
                      child: IslandsButton(),
                    ),
                  ],
                  // Above where an offer's buttons were a moment ago.
                  SizedBox(
                    height: card == PanelSize.closed && offers
                        ? OfferButtons.reach
                        : 4,
                  ),
                  StationPanel(home: home),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: WelcomeShowHost(home: home, pop: pop),
        ),
      ],
    );
  }

  /// Before the sprite bank exists: the nearest station by layout.
  String? _nearestAny(Offset p) {
    String? best;
    var bestD = 48.0;
    for (final s in town.scene.sprites) {
      if (!s.tappable || s.id.startsWith('hire_')) continue;
      final at = home.camera.toScreen(
        WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45),
      );
      final d = (at - p).distance * (s.id.startsWith('drop_') ? 3 : 1);
      if (d < bestD) {
        bestD = d;
        best = s.id;
      }
    }
    return best;
  }
}

/// Whether any minigame can be played or built yet.
bool _minigamesOpen(GameState g) =>
    Minigames.shipped.any((d) => MinigameRules.available(g, d));

/// Brings the camera back over the Moon Well (1.5). Shows only once the
/// map has been moved well away from it, or zoomed.
class CenterButton extends StatelessWidget {
  const CenterButton({super.key, required this.home});

  final HomeController home;

  /// Whether the square is far enough away to need the way back.
  static bool lost(HomeController home) {
    final vp = home.camera.viewport;
    if (vp.isEmpty) return false;
    final p = home.camera.toScreen(home.camera.home);
    return (p - vp.center(Offset.zero)).distance > vp.shortestSide * 0.6 ||
        (home.camera.zoom - 1).abs() > 0.35;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: home.camera,
    builder: (context, _) => !lost(home)
        ? const SizedBox.shrink()
        : Tooltip(
            message: tr('Center'),
            child: Semantics(
              button: true,
              label: tr('Center on the Moon Well'),
              excludeSemantics: true,
              child: InkResponse(
                key: const Key('center-map'),
                radius: 26,
                onTap: () => home.flyTo(home.camera.home, zoom: 1),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xE62F2468),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Palette.moonGold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: const Icon(
                    Icons.my_location_rounded,
                    size: 22,
                    color: Palette.moonGold,
                  ),
                ),
              ),
            ),
          ),
  );
}

/// While the town's pictures come in: how far they are. The first time on
/// a cheap phone takes seconds, and an empty meadow looked broken (QA, 1.5
/// playtest). Once everything is there it never comes back.
class TownLoading extends StatefulWidget {
  const TownLoading({
    super.key,
    required this.bank,
    required this.names,
    this.gaveUp,
  });

  final SpriteBank bank;
  final Iterable<String> Function() names;

  /// Turns true when nobody waits for the rest any more.
  final ValueListenable<bool>? gaveUp;

  @override
  State<TownLoading> createState() => _TownLoadingState();
}

class _TownLoadingState extends State<TownLoading> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (_done) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([widget.bank, widget.gaveUp]),
      builder: (context, _) {
        final share = widget.bank.share(widget.names());
        if (share >= 1 || (widget.gaveUp?.value ?? false)) _done = true;
        if (_done) return const SizedBox.shrink();
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Container(
            key: const Key('town-loading'),
            constraints: const BoxConstraints(maxWidth: 240),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xE62F2468),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IslandPic('brand_mark', height: 128),
                const SizedBox(height: 6),
                Txt(
                  'Luma is lighting the lamps…',
                  textAlign: TextAlign.center,
                  style: baloo(15, weight: 700),
                ),
                const SizedBox(height: 8),
                SoftBar(value: share, height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A line of news in the middle of the map.
class _PopPainter extends CustomPainter {
  _PopPainter({
    required this.pops,
    required this.bank,
    required this.camera,
    required this.clock,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<_Pop> pops;
  final SpriteBank? bank;
  final WorldCamera camera;
  final double Function() clock;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock();
    for (final p in pops) {
      final life = p.big ? 2.2 : 1.4;
      final k = ((now - p.born) / life).clamp(0.0, 1.0);
      var at = camera.toScreen(p.at) - Offset(0, 46 * k);
      var shrink = 1.0;
      if (p.toCounter && k > 0.45) {
        final f = Curves.easeInCubic.transform((k - 0.45) / 0.55);
        at = Offset.lerp(at, const Offset(70, 44), f)!;
        shrink = 1 - 0.5 * f;
      }
      final alpha = k < 0.7 ? 1.0 : 1 - (k - 0.7) / 0.3;
      final scale = k < 0.12 ? 0.6 + k / 0.12 * 0.4 : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: tr(p.text),
          style: baloo(p.big ? 22 : 17, weight: 800, color: p.color).copyWith(
            color: p.color.withValues(alpha: alpha),
            // An outline, readable over bright roofs.
            shadows: [
              for (final o in const [
                Offset(1.2, 1.2),
                Offset(-1.2, 1.2),
                Offset(1.2, -1.2),
                Offset(-1.2, -1.2),
              ])
                Shadow(
                  color: const Color(0xFF0E0C2A).withValues(alpha: alpha),
                  offset: o,
                  blurRadius: 1,
                ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Whole words, also over a building at the edge of the screen.
      final half = tp.width / 2 + 6;
      if (half * 2 < size.width) {
        at = Offset(at.dx.clamp(half, size.width - half), at.dy);
      }
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(scale * shrink);
      final f = p.goods == null ? null : bank?.frame(p.goods!);
      if (f != null) {
        final from = f.color.rect;
        const h = 22.0;
        final w = h * from.width / from.height;
        canvas.drawImageRect(
          f.color.page,
          from,
          Rect.fromLTWH(-tp.width / 2 - w - 3, -h / 2, w, h),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(255, 255, 255, alpha),
        );
      }
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PopPainter old) => true;
}

/// The station card in a panel sliding up from the bottom of the map, at
/// one of three sizes (1.4): full, a peek strip (name, level, one Upgrade
/// button and its price), or closed. Swipe it up or down, or use the
/// chevron; the last size is kept for the session.
/// How far the full card was pulled down past its top in this drag.
double _pull = 0;

/// Whether that drag began at the top of the card's list.
bool _pullFromTop = false;

class StationPanel extends ConsumerWidget {
  const StationPanel({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = home.selected;
    final generation = home.cardGeneration;
    final size = home.panelSize;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final maxH = MediaQuery.sizeOf(context).height * 0.5;
    final Widget child;
    if (selected == null) {
      child = const SizedBox.shrink(key: ValueKey('no-card'));
    } else {
      Widget guide(Widget c) => GuideScope(
        upgradeKey: home.upgradeKey,
        hireKey: home.hireKey,
        changes: home,
        // Only the card at the current size owns the guide's keys (the
        // one sliding away during a resize does not).
        current: () =>
            home.cardGeneration == generation && home.panelSize == size,
        child: c,
      );
      final peek = size == PanelSize.peek;
      child = GestureDetector(
        key: ValueKey('panel-${selected.spriteId}-${size.name}'),
        onVerticalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v > 300) home.shrinkPanel();
          if (v < -300) home.growPanel();
        },
        // The full card scrolls: pulling down past its top shrinks it.
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.axis != Axis.vertical) return false;
            if (n is ScrollStartNotification) {
              _pull = 0;
              _pullFromTop = n.metrics.pixels <= n.metrics.minScrollExtent;
            }
            if (_pullFromTop &&
                n is OverscrollNotification &&
                n.dragDetails != null) {
              _pull += n.overscroll;
              if (_pull < -24 && home.panelSize == PanelSize.full) {
                _pull = 0;
                home.shrinkPanel();
              }
            }
            return false;
          },
          child: Container(
            key: const Key('station-panel'),
            constraints: BoxConstraints(maxHeight: maxH),
            decoration: BoxDecoration(
              color: Palette.card.withValues(alpha: 0.97),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Palette.moonGold.withValues(alpha: 0.5),
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x88000010), blurRadius: 20),
              ],
            ),
            child: peek
                ? guide(
                    PeekCard(
                      selected: selected,
                      onGrow: home.growPanel,
                      onClose: () => home.select(null),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: true,
                        label: tr('Make the card smaller'),
                        excludeSemantics: true,
                        child: InkResponse(
                          key: const Key('panel-peek'),
                          onTap: home.shrinkPanel,
                          radius: 28,
                          // A grab handle: wide and tall enough for a thumb.
                          child: const SizedBox(
                            width: 120,
                            height: 40,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Palette.textDim,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          key: const Key('station-panel-scroll'),
                          padding: const EdgeInsets.fromLTRB(16, 0, 8, 14),
                          child: guide(
                            StationCard(
                              selected: selected,
                              onClose: () => home.select(null),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 220),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => SizeTransition(
        sizeFactor: a,
        alignment: Alignment.bottomCenter,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Arrows at the screen edge for stations that are ready (or stuck) but
/// off screen (1.4); a tap on one glides the camera there. One for each side
/// of the screen, to the nearest: a late town has a dozen ready at once, and
/// their arrows lay over each other (1.9).
class EdgeArrows extends ConsumerWidget {
  const EdgeArrows({super.key, required this.home, required this.town});

  final HomeController home;
  final TownScene town;

  /// The arrows now: (where on screen, the station's world point, ready).
  static List<(Offset, WorldPoint, bool)> arrows(
    TownScene town,
    HomeController home,
    Size size,
    EdgeInsets clear,
  ) {
    // By side: 0 left, 1 right, 2 up, 3 down. A ready one goes before a
    // stuck one, a near one before a far one.
    final best = <int, (double, (Offset, WorldPoint, bool))>{};
    final box = Rect.fromLTRB(
      clear.left,
      clear.top,
      size.width - clear.right,
      size.height - clear.bottom,
    );
    if (box.width <= 0 || box.height <= 0) return const [];
    // In view is in view, also right next to the bars: only the arrows
    // themselves keep [clear] of them.
    final seen = Rect.fromLTRB(
      0,
      math.min(100, clear.top),
      size.width,
      size.height - (home.selected == null ? 90 : clear.bottom),
    );
    for (final s in town.scene.sprites) {
      final fx = s.fx;
      if (fx == null || fx.ready == ReadyKind.none || s.silhouette) continue;
      final p = home.camera.toScreen(WorldPoint(s.pos.x, s.pos.z, 0.5));
      if (box.contains(p) || seen.contains(p)) continue;
      final at = Offset(
        p.dx.clamp(box.left, box.right),
        p.dy.clamp(box.top, box.bottom),
      );
      final off = p - at;
      final side = off.dx.abs() >= off.dy.abs()
          ? (off.dx < 0 ? 0 : 1)
          : (off.dy < 0 ? 2 : 3);
      final ready = fx.ready == ReadyKind.ready;
      final far = off.distance + (ready ? 0 : 1e6);
      if ((best[side]?.$1 ?? double.infinity) <= far) continue;
      best[side] = (far, (at, s.pos, ready));
    }
    final out = <(Offset, WorldPoint, bool)>[];
    for (final (_, a)
        in best.values.toList()..sort((a, b) => a.$1.compareTo(b.$1))) {
      // Two sides can meet in a corner: the nearer one stays.
      if (out.every((o) => (o.$1 - a.$1).distance >= 48)) out.add(a);
    }
    return out;
  }

  /// Keeps arrows clear of the HUD at the top, the icons at the sides and
  /// the mission below.
  static const clear = EdgeInsets.fromLTRB(108, 185, 108, 220);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(gameProvider.select((m) => m.game));
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: Listenable.merge([home, home.camera]),
        builder: (context, _) {
          // The bars start under the phone's own, and the mission needs a
          // second line on a narrow one.
          final pad = MediaQuery.paddingOf(context);
          final line = box.maxWidth < 350 ? 36.0 : 0.0;
          final list = arrows(
            town,
            home,
            box.biggest,
            clear + EdgeInsets.only(top: pad.top, bottom: pad.bottom + line),
          );
          return Stack(
            children: [
              for (final (i, (at, world, ready)) in list.indexed)
                Positioned(
                  left: at.dx - 24,
                  top: at.dy - 24,
                  width: 48,
                  height: 48,
                  child: Semantics(
                    button: true,
                    label: trn(
                      trn(ready ? 'A station is ready' : 'A station is stuck'),
                    ),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: Key('edge-arrow-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => home.flyTo(
                        world,
                        duration: const Duration(milliseconds: 500),
                      ),
                      child: Center(
                        child: Transform.rotate(
                          angle: math.atan2(
                            home.camera.toScreen(world).dy - at.dy,
                            home.camera.toScreen(world).dx - at.dx,
                          ),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: ready
                                  ? const Color(0xEEFFF6E0)
                                  : const Color(0xE6524E73),
                              shape: BoxShape.circle,
                              border: Border.all(color: Palette.moonGold),
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: ready
                                  ? const Color(0xFF3A2A12)
                                  : const Color(0xFFE4DCFF),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
