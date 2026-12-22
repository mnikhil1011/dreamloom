import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../world/frame_budget.dart';
import '../world/sprite_bank.dart';
import '../world/world_camera.dart';
import '../world/world_scene.dart';
import '../world/world_view.dart';
import '../../config/minigames.dart';
import '../companions/active_companion_overlay.dart';
import 'ask_luma.dart';
import 'home_controller.dart';
import 'minigame_entry.dart';
import 'sprite_source.dart';
import 'station_cards.dart';
import 'town_map.dart';
import 'welcome_show.dart';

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
  _Pop(this.text, this.at, this.color, this.born, {this.big = false});
  final String text;
  final WorldPoint at;
  final Color color;
  final double born;
  final bool big;
}

class WorldHomeState extends ConsumerState<WorldHome>
    with SingleTickerProviderStateMixin {
  SpriteBank? _bank;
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
    final hadBanner = _banner != null;
    _expire();
    _fxFrame.value++;
    if (hadBanner != (_banner != null)) setState(() {});
    if (_pops.isEmpty && _banner == null) {
      _fx.stop();
      _fxBase = _fxTime;
    }
  });
  Timer? _fxTimer;

  void _expire() {
    _pops.removeWhere((p) => _now - p.born > (p.big ? 2.2 : 1.4));
    final b = _banner;
    if (b != null && _now - b.$3 >= 3.2) _banner = null;
  }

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
      setState(() {
        _pops.clear();
        _banner = null;
      });
    });
  }

  Map<String, int> _levels = {};
  (String, String, double)? _banner;
  bool _loadFailed = false;

  HomeController get home => widget.home;
  double get _now => _fxTime;
  WorldViewState? get _view => home.worldKey.currentState;

  @override
  void initState() {
    super.initState();
    home.animate = widget.animate;
    home.addListener(_onHome);
    final g = ref.read(gameProvider).game!;
    town.sync(g, ref.read(gameProvider.notifier).now);
    _levels = _fingerprint(g);
    unawaited(_loadBank());
  }

  Future<void> _loadBank() async {
    try {
      final bank = await ref.read(spriteBankLoaderProvider)();
      if (!mounted) {
        bank.dispose();
        return;
      }
      setState(() => _bank = bank);
    } catch (e) {
      debugPrint('Sprite bank failed to load: $e');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _onHome() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    home.removeListener(_onHome);
    _fxTimer?.cancel();
    _fx.dispose();
    _fxFrame.dispose();
    _bank?.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- syncing

  /// Levels that, when they grow, the map celebrates.
  static Map<String, int> _fingerprint(GameState g) => {
    'well': g.well.level,
    'post': g.post.level * 1000 + g.post.carriers * 10 + g.post.speed,
    for (var i = 0; i < g.looms.length; i++)
      'loom_$i': g.looms[i].level * 100 + g.looms[i].upgrades,
    for (var i = 0; i < g.looms.length; i++)
      'helper_$i': g.looms[i].hasHelper ? 1 : 0,
    for (final id in keeperStations)
      'keeper_${id.name}': g.station(id).keeper ? g.station(id).keeperLevel : 0,
    'works': Machine.values.fold(
      0,
      (a, m) => a * 100 + g.station(StationId.works).track(m),
    ),
    for (final id in townStations) id.name: g.station(id).level,
    'market': g.station(StationId.market).level,
  };

  void _sync(GameState g) {
    final now = ref.read(gameProvider.notifier).now;
    final ev = town.sync(g, now);
    final bank = _bank;
    if (ev.namesChanged && bank != null) {
      unawaited(bank.ensure(town.scene.spriteNames));
    }
    for (final d in ev.opened) {
      _reveal(d);
    }
    final levels = _fingerprint(g);
    levels.forEach((id, v) {
      final before = _levels[id] ?? 0;
      if (v > before) _celebrate(id, g, grew: ev.grew.contains(_spriteFor(id)));
    });
    _levels = levels;
  }

  String _spriteFor(String id) {
    if (id.startsWith('keeper_')) return id;
    if (id.startsWith('helper_')) return 'loom_${id.substring(7)}';
    return switch (id) {
      'library' => 'library',
      _ => id,
    };
  }

  void _celebrate(String id, GameState g, {bool grew = false}) {
    final sprite = _spriteFor(id);
    final s = town.scene.byId(sprite);
    if (s == null) return;
    final text = id.startsWith('keeper_')
        ? 'Hired!'
        : id.startsWith('helper_')
        ? 'Helper hired!'
        : grew
        ? 'New storey!'
        : 'Level up!';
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

  /// A district just opened: roll the mist back, fly there, cheer.
  void _reveal(DistrictId d) {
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
    setState(() => _banner = ('district-revealed', '$name is open!', _now));
    pop('$name!', WorldPoint(c.x, c.z, 2.4), big: true);
  }

  /// Floats [text] up from [at].
  void pop(
    String text,
    WorldPoint at, {
    Color color = Palette.windowGlow,
    bool big = false,
  }) {
    _pops.add(_Pop(text, at, color, _now, big: big));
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

  void _onTap(WorldHit hit) {
    switch (hit) {
      case SpriteHit(:final sprite):
        tapSprite(sprite.id);
      case MistHit(:final zone):
        _mistInfo(zone);
      case GroundHit(:final screen):
        final near = _nearest(screen);
        if (near != null) {
          near.squashAt = _view?.time;
          tapSprite(near.id);
        }
    }
  }

  /// A tappable sprite near [p] whose art isn't loaded (slow phones):
  /// stations stay usable before their pictures arrive.
  WorldSprite? _nearest(Offset p) {
    WorldSprite? best;
    var bestD = 44.0 * home.camera.zoom;
    for (final s in town.scene.sprites) {
      if (!s.tappable || s.silhouette) continue;
      if (_bank?.frame(s.nameAt(0)) != null) continue;
      final at = home.camera.toScreen(
        WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45),
      );
      final d = (at - p).distance;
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
    final view = Engine.districts(g).firstWhere((v) => v.def.id == d);
    final p = view.progress;
    _banner = (
      'mist-info',
      '${zone.title}: ${p?.text ?? 'opening soon'}',
      _now,
    );
    _runFx();
    setState(() {});
  }

  /// Does what tapping map sprite [id] does.
  void tapSprite(String id) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final s = town.scene.byId(id);
    final at = s?.pos ?? TownMap.home;
    final seq = TownScene.momentSeq(id);
    if (seq != null) return _tapMoment(seq, at);
    if (id.startsWith('keeper_')) {
      final station = StationId.values.firstWhere(
        (x) => x.name == id.substring(7),
        orElse: () => StationId.well,
      );
      if (StationRules.canUseSkill(g, station, c.now)) {
        c.useKeeperSkill(station);
        pop('${skillName(station)}!', WorldPoint(at.x, at.z, 1.4), big: true);
        _view?.sparks(at, count: 20, color: Palette.aurora[0]);
      }
      return _open(StationRef(station));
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
    }
    final r = StationRef.fromSprite(id);
    if (r == null) return;
    _act(r, g, at);
    // In the first three guided steps a tap just does the thing; cards
    // come in with the upgrade step.
    if (g.tutorialStep >= 3) _open(r);
  }

  /// The station's own tap: draw, spin, send, run.
  void _act(StationRef r, GameState g, WorldPoint at) {
    final c = ref.read(gameProvider.notifier);
    final lift = WorldPoint(at.x, at.z, 1.3);
    switch (r.station) {
      case StationId.well:
        if (g.well.keeper) {
          pop('The keeper is on it', lift);
          return;
        }
        final before = c.game;
        c.tapWell();
        if (!identical(before, c.game)) {
          _view?.sparks(
            WorldPoint(at.x, at.z, 0.4),
            count: 18,
            color: const Color(0xFF8FD8FF),
            cap: budget.particleCap,
          );
          pop('Splash!', lift, color: const Color(0xFFB8E8FF));
        } else if (g.well.running) {
          pop('Drawing…', lift);
        }
      case StationId.looms:
        final l = g.looms[r.loom];
        if (!l.owned || l.hasHelper) return;
        final before = c.game;
        c.tapLoom(r.loom);
        if (!identical(before, c.game)) {
          _view?.sparks(
            at,
            count: 14,
            color: Color(Engine.loomDef(g, r.loom).color),
            cap: budget.particleCap,
          );
          pop('Spin!', lift, color: Color(Engine.loomDef(g, r.loom).color));
        } else if (g.well.stock <= 0) {
          pop('Needs moonlight', lift, color: Palette.textDim);
        }
      case StationId.post:
        if (!Pipeline.postOpen(g) || g.post.keeper) return;
        final before = c.game;
        c.tapPost();
        if (!identical(before, c.game)) {
          _view?.sparks(
            at,
            count: 16,
            color: Palette.moonGold,
            cap: budget.particleCap,
            speed: 300,
          );
          pop(
            '+${formatNumber(Pipeline.roundLoad(g))} sent',
            lift,
            color: Palette.moonGold,
          );
        } else if (g.porch <= 0) {
          pop('Porches empty', lift, color: Palette.textDim);
        }
      case StationId.works:
        final before = c.game;
        c.runLine();
        if (!identical(before, c.game)) pop('Line running!', lift);
      default:
        break;
    }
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
      gain > 0 ? '$word +${Economy.format(gain, after)}' : word,
      WorldPoint(at.x, at.z, at.y + 1.0),
      big: true,
    );
  }

  Future<void> _merchant(MomentView m) async {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('merchant-offer'),
        title: Text('The dream merchant', style: baloo(20, weight: 800)),
        content: Text(
          'A ${rarityName(m.rarity).toLowerCase()} helper card for '
          '${Economy.format(m.price, g)} dreamlight?',
          style: baloo(15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, thanks'),
          ),
          FilledButton(
            key: const Key('merchant-buy'),
            onPressed: g.dreamlight >= m.price
                ? () => Navigator.pop(context, true)
                : null,
            child: const Text('Buy'),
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
    final selected = home.selected;
    final size = MediaQuery.sizeOf(context);
    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home.select(null);
      },
      child: Stack(
        key: const Key('world-home'),
        children: [
          Positioned.fill(
            child: bank == null
                ? _Placeholder(failed: _loadFailed)
                : WorldView(
                    key: home.worldKey,
                    scene: town.scene,
                    bank: bank,
                    camera: home.camera,
                    budget: budget,
                    onTap: _onTap,
                    frozenTime: widget.animate ? null : 2.3,
                    semanticLabel: 'Town map',
                  ),
          ),
          if (bank == null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (d) {
                  final near = _nearestAny(d.localPosition);
                  if (near != null) tapSprite(near);
                },
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _PopPainter(
                  pops: _pops,
                  camera: home.camera,
                  clock: () => _now,
                  repaint: Listenable.merge([_fxFrame, home.camera]),
                ),
              ),
            ),
          ),
          if (_banner != null && _now - _banner!.$3 < 3.2)
            Positioned(
              left: 24,
              right: 24,
              top: size.height * 0.22,
              child: IgnorePointer(
                child: Center(
                  child: _BannerToast(key: Key(_banner!.$1), text: _banner!.$2),
                ),
              ),
            ),
          // The active companion floats in the lower left, clear of the
          // HUD chips above and the station panel (which slides over it).
          Positioned.fill(
            child: ActiveCompanionOverlay(
              animate: widget.animate,
              padding: const EdgeInsets.fromLTRB(12, 160, 12, 20),
            ),
          ),
          if (ref.watch(gameProvider.select((m) => _minigamesOpen(m.game!))))
            Positioned(
              right: 12,
              bottom: 20,
              child: _MinigamesButton(
                onTap: () => unawaited(openTownMinigame(context, ref)),
              ),
            ),
          // Clear of side system bars (landscape), and not too wide on
          // tablets.
          Positioned(
            left: MediaQuery.paddingOf(context).left,
            right: MediaQuery.paddingOf(context).right,
            bottom: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: StationPanel(home: home),
              ),
            ),
          ),
          Positioned.fill(
            child: WelcomeShowHost(home: home, pop: pop),
          ),
        ],
      ),
    );
  }

  /// Before the sprite bank exists: the nearest station by layout.
  String? _nearestAny(Offset p) {
    String? best;
    var bestD = 48.0;
    for (final s in town.scene.sprites) {
      if (!s.tappable) continue;
      final at = home.camera.toScreen(
        WorldPoint(s.pos.x, s.pos.z, s.pos.y + 0.45),
      );
      final d = (at - p).distance;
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

/// The round "Games" button on the map: every minigame in one sheet.
class _MinigamesButton extends StatelessWidget {
  const _MinigamesButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Minigames',
    excludeSemantics: true,
    child: GestureDetector(
      key: const Key('open-minigames'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
        decoration: BoxDecoration(
          color: const Color(0xE61B1842),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Palette.aurora[1].withValues(alpha: 0.7)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sports_esports_rounded, color: Palette.aurora[1]),
            const SizedBox(width: 6),
            Text('Games', style: baloo(14, weight: 800)),
          ],
        ),
      ),
    ),
  );
}

/// Shown until the sprites arrive: the night sky and a soft line.
class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.failed});
  final bool failed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0E0C2A), Color(0xFF1B1846), Color(0xFF2B5079)],
      ),
    ),
    child: Center(
      child: Text(
        failed
            ? 'The town is resting its eyes.'
            : 'Luma is lighting the lamps…',
        style: baloo(15, color: Palette.textDim),
      ),
    ),
  );
}

class _BannerToast extends StatelessWidget {
  const _BannerToast({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xE61B1842),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.moonGold.withValues(alpha: 0.7)),
      boxShadow: [
        BoxShadow(
          color: Palette.moonGold.withValues(alpha: 0.3),
          blurRadius: 18,
        ),
      ],
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: baloo(17, weight: 800, color: Palette.text),
    ),
  );
}

class _PopPainter extends CustomPainter {
  _PopPainter({
    required this.pops,
    required this.camera,
    required this.clock,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<_Pop> pops;
  final WorldCamera camera;
  final double Function() clock;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock();
    for (final p in pops) {
      final life = p.big ? 2.2 : 1.4;
      final k = ((now - p.born) / life).clamp(0.0, 1.0);
      final at = camera.toScreen(p.at) - Offset(0, 46 * k);
      final alpha = k < 0.7 ? 1.0 : 1 - (k - 0.7) / 0.3;
      final scale = k < 0.12 ? 0.6 + k / 0.12 * 0.4 : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: p.text,
          style: baloo(p.big ? 22 : 17, weight: 800, color: p.color).copyWith(
            color: p.color.withValues(alpha: alpha),
            shadows: [
              Shadow(
                color: const Color(0xFF0E0C2A).withValues(alpha: alpha),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(scale);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PopPainter old) => true;
}

/// The station card in a panel sliding up from the bottom of the map.
class StationPanel extends ConsumerWidget {
  const StationPanel({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = home.selected;
    final generation = home.cardGeneration;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final maxH = MediaQuery.sizeOf(context).height * 0.5;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 260),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a),
        child: child,
      ),
      child: selected == null
          ? const SizedBox.shrink(key: ValueKey('no-card'))
          : GestureDetector(
              key: ValueKey('panel-${selected.spriteId}'),
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 300) home.select(null);
              },
              child: Container(
                key: const Key('station-panel'),
                constraints: BoxConstraints(maxHeight: maxH),
                decoration: BoxDecoration(
                  color: Palette.card.withValues(alpha: 0.97),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: Palette.moonGold.withValues(alpha: 0.5),
                    ),
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x88000010), blurRadius: 20),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Palette.textDim,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        key: const Key('station-panel-scroll'),
                        padding: const EdgeInsets.fromLTRB(16, 2, 8, 14),
                        child: GuideScope(
                          upgradeKey: home.upgradeKey,
                          hireKey: home.hireKey,
                          changes: home,
                          current: () => home.cardGeneration == generation,
                          child: StationCard(
                            selected: selected,
                            onClose: () => home.select(null),
                            onGo: (r) {
                              home.select(r);
                              final p = r.station == StationId.looms
                                  ? TownMap.loomPlots[r.loom]
                                  : TownMap.stationPoint(r.station);
                              home.showAbovePanel(p);
                            },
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
}
