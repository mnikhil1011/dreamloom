import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'frame_budget.dart';
import 'sprite_bank.dart';
import 'sprite_catalog.dart';
import 'world_camera.dart';
import 'world_painter.dart';
import 'world_scene.dart';
import 'world_view.dart';
import '../../ui/widgets/txt.dart';

/// The loom colours of the mock-ups (tool/render3d/layouts.js `LOOM`).
abstract final class LoomTints {
  static const flying = Color(0xFF8FC9FF);
  static const sweet = Color(0xFFFFA8D2);
  static const ocean = Color(0xFF7FE3D4);
  static const friends = Color(0xFFFFC59E);
  static const adventure = Color(0xFFA8E6A1);
  static const music = Color(0xFFD3B5FF);
  static const space = Color(0xFFA99BFF);
  static const time = Color(0xFFFFD27A);
}

/// A hex cell centre, as in layouts.js: `[2q + r, 0, √3·r]`.
WorldPoint hex(double q, double r) => WorldPoint(2 * q + r, math.sqrt(3) * r);

/// Where the Loomworks sits on the big map (layouts.js `map()`).
const loomworksCentre = WorldPoint(7, -4);

/// Where the demo puts its locked district: in front of the square, so a
/// portrait screen shows both. (On the real map it is [loomworksCentre].)
const demoLockedCentre = WorldPoint(6.6, 5.8);

/// Lantern Square as laid out in the mock-ups (layouts.js `village()`),
/// with walking townsfolk, Luma hovering by the well, a Snorebat, and the
/// Loomworks locked under mist with its "?" sign. Used for screenshots,
/// tests and as the integrator's starting layout.
WorldScene lanternSquareDemo({
  bool withLockedLoomworks = true,
  WorldPoint lockedAt = demoLockedCentre,
}) {
  WorldSprite s(
    String id,
    String sprite,
    WorldPoint p, {
    double scale = 1,
    Color? tint,
    double glow = 1,
    double pulse = 0,
    bool tappable = false,
    String? label,
  }) => WorldSprite(
    id: id,
    sprite: sprite,
    pos: p,
    scale: scale,
    tint: tint,
    glow: glow,
    pulse: pulse,
    tappable: tappable,
    semanticLabel: label,
  );

  final sprites = <WorldSprite>[
    s(
      'well',
      'moon_well',
      const WorldPoint(0, 0),
      glow: 0.5,
      pulse: 0.2,
      tappable: true,
      label: 'Moon Well',
    ),
    s(
      'loom_0',
      'loom_workshop_4',
      hex(-1, -1),
      tint: LoomTints.flying,
      tappable: true,
      label: 'Flying dreams loom',
    ),
    s(
      'loom_1',
      'loom_workshop_3',
      hex(2, -2),
      tint: LoomTints.sweet,
      tappable: true,
      label: 'Sweet dreams loom',
    ),
    s(
      'loom_2',
      'loom_workshop_2',
      hex(-2, 1),
      tint: LoomTints.ocean,
      tappable: true,
      label: 'Ocean dreams loom',
    ),
    s(
      'loom_3',
      'loom_workshop_1',
      hex(2, 0),
      tint: LoomTints.friends,
      tappable: true,
      label: 'Friendship dreams loom',
    ),
    s(
      'loom_4',
      'loom_workshop_2',
      hex(-1, 2),
      tint: LoomTints.music,
      tappable: true,
      label: 'Music dreams loom',
    ),
    s('cottage_0', 'village_cottage_a', const WorldPoint(3.2, 2.6)),
    s(
      'post',
      'dream_post',
      hex(0, -2.6),
      scale: 0.9,
      tappable: true,
      label: 'Dream Post',
    ),
    s('tree_0', 'tree_pine', const WorldPoint(-4.6, -0.2)),
    s('tree_1', 'tree_blossom', const WorldPoint(1.0, -3.0)),
    s('tree_2', 'tree_pine_small', const WorldPoint(4.3, -1.6)),
    s('tree_3', 'tree_blossom', const WorldPoint(-3.2, 4.5)),
    s('tree_4', 'tree_pine', const WorldPoint(5.2, 2.6)),
    s('tree_5', 'tree_pine_small', const WorldPoint(-5.6, 2.2)),
    s('tree_6', 'tree_grove', const WorldPoint(-5.4, -3.6)),
    s('tree_7', 'tree_pine', const WorldPoint(-2.4, -5.4)),
    s('tree_8', 'tree_blossom', const WorldPoint(3.8, -4.6)),
    s('lamp_0', 'lamp_post_friendly', const WorldPoint(1.3, 1.0)),
    s('lamp_1', 'lamp_post_double', const WorldPoint(-1.4, -1.2)),
    s('lamp_2', 'lamp_post_banner_pink', const WorldPoint(1.6, -1.4)),
    s('lamp_3', 'lamp_post_friendly', const WorldPoint(-1.6, 1.3)),
    s('crates', 'crates', const WorldPoint(-2.6, -0.1)),
    s('perch', 'luma_perch', const WorldPoint(2.6, 1.2), tappable: true),
    s(
      'wellkeeper',
      'wellkeeper_l10_idle',
      const WorldPoint(0.55, -0.95),
      tappable: true,
      label: 'Well-keeper',
    ),
    WorldSprite(
      id: 'luma',
      frames: SpriteAnims.lumaHover,
      fps: 10,
      pos: const WorldPoint(1.2, 1.9, 1.4),
      bob: 0.12,
      flicker: 0.05,
      semanticLabel: 'Luma',
    ),
    WorldSprite(
      id: 'snorebat',
      frames: SpriteAnims.companionFloat('snorebat'),
      fps: 6,
      pos: const WorldPoint(-0.9, 0.9, 1.0),
      bob: 0.1,
      flicker: 0.05,
      semanticLabel: 'Snorebat',
    ),
  ];

  // Townsfolk strolling the lanes between the well and the workshops.
  final ring = [
    for (var i = 0; i < 8; i++)
      WorldPoint(
        math.cos(i / 8 * math.pi * 2) * 2.05,
        math.sin(i / 8 * math.pi * 2) * 2.05,
      ),
  ];
  final walkers = <Walker>[
    Walker(
      id: 'walker_blue',
      walk: SpriteAnims.villagerWalk('blue'),
      idle: SpriteAnims.villagerIdle('blue'),
      path: ring,
      start: 0.4,
    ),
    Walker(
      id: 'walker_pink',
      walk: SpriteAnims.villagerWalk('pink'),
      idle: SpriteAnims.villagerIdle('pink'),
      path: ring.reversed.toList(),
      start: 5.1,
    ),
    Walker(
      id: 'walker_mint',
      walk: SpriteAnims.villagerWalk('mint'),
      idle: SpriteAnims.villagerIdle('mint'),
      path: const [
        WorldPoint(-0.6, 1.4),
        WorldPoint(-0.3, 3.0),
        WorldPoint(-2.0, 2.6),
        WorldPoint(-1.8, 1.0),
      ],
      start: 1.2,
    ),
    Walker(
      id: 'walker_lavender',
      walk: SpriteAnims.villagerWalk('lavender'),
      idle: SpriteAnims.villagerIdle('lavender'),
      path: const [
        WorldPoint(1.9, 1.9),
        WorldPoint(3.0, 0.4),
        WorldPoint(2.2, -1.2),
        WorldPoint(1.2, 0.6),
      ],
      start: 2.0,
    ),
    Walker(
      id: 'postmaster',
      walk: SpriteAnims.keeperWalk(KeeperRole.postmaster, 5),
      idle: SpriteAnims.keeperIdle(KeeperRole.postmaster, 5),
      path: const [
        WorldPoint(-0.3, -2.0),
        WorldPoint(-1.8, -3.4),
        WorldPoint(-0.8, -1.4),
      ],
      start: 0.5,
      semanticLabel: 'Postmaster',
    ),
    Walker(
      id: 'carrier',
      walk: SpriteAnims.villagerWalk('blue'),
      idle: SpriteAnims.villagerIdle('blue'),
      path: const [
        WorldPoint(-2.2, 0.6),
        WorldPoint(-1.0, -0.6),
        WorldPoint(0.6, -2.4),
        WorldPoint(-0.6, -1.0),
      ],
      start: 3.3,
    ),
  ];

  final mists = <MistZone>[];
  if (withLockedLoomworks) {
    WorldPoint at(double dx, double dz) =>
        WorldPoint(lockedAt.x + dx, lockedAt.z + dz);
    sprites.addAll([
      WorldSprite(
        id: 'lw_hall',
        sprite: 'loomworks_hall_1',
        pos: at(-0.6, -0.9),
        silhouette: true,
        tappable: false,
      ),
      WorldSprite(
        id: 'lw_polisher',
        sprite: 'machine_polisher_1',
        pos: at(1.5, 1),
        silhouette: true,
        tappable: false,
      ),
      WorldSprite(
        id: 'lw_belt',
        sprite: 'conveyor_x_1',
        pos: at(-0.5, 1.8),
        silhouette: true,
        tappable: false,
      ),
      WorldSprite(
        id: 'lw_sign',
        sprite: 'mist_sign',
        pos: at(0.25, 0.25),
        scale: 1.1,
        overMist: true,
        pulse: 0.3,
        semanticLabel: 'Locked: Loomworks',
      ),
    ]);
    mists.add(
      MistZone(
        id: 'loomworks',
        centre: lockedAt,
        radius: 3.2,
        title: 'Loomworks',
        hint: 'You hear machines humming…',
      ),
    );
  }

  return WorldScene(
    grounds: const [GroundPatch('ground_meadow', WorldPoint(0, 0))],
    sprites: sprites,
    walkers: walkers,
    mists: mists,
    bounds: const Rect.fromLTRB(-19, -19, 19, 19),
    home: const WorldPoint(-0.9, -0.9),
    groundRadius: 14.5,
  );
}

/// A self-contained preview: loads the bank, shows Lantern Square and a
/// small performance readout. Handy in a debug menu.
class WorldDemoScreen extends StatefulWidget {
  const WorldDemoScreen({super.key, this.bank, this.showStats = true});

  final SpriteBank? bank;
  final bool showStats;

  @override
  State<WorldDemoScreen> createState() => _WorldDemoScreenState();
}

class _WorldDemoScreenState extends State<WorldDemoScreen> {
  SpriteBank? _bank;
  final _scene = lanternSquareDemo();
  final _camera = WorldCamera(centre: const WorldPoint(-0.9, -0.9));
  final _budget = FrameBudget();
  final _stats = WorldPaintStats();

  @override
  void initState() {
    super.initState();
    if (widget.bank != null) {
      _bank = widget.bank;
    } else {
      unawaited(
        SpriteBank.load().then((b) {
          if (mounted) setState(() => _bank = b);
        }),
      );
    }
  }

  @override
  void dispose() {
    if (widget.bank == null) _bank?.dispose();
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bank = _bank;
    if (bank == null) return const ColoredBox(color: Color(0xFF14123A));
    return Stack(
      children: [
        Positioned.fill(
          child: WorldView(
            scene: _scene,
            bank: bank,
            camera: _camera,
            budget: _budget,
            stats: _stats,
          ),
        ),
        if (widget.showStats)
          Positioned(
            left: 8,
            bottom: 8,
            child: _StatsReadout(stats: _stats, budget: _budget, bank: bank),
          ),
      ],
    );
  }
}

class _StatsReadout extends StatefulWidget {
  const _StatsReadout({
    required this.stats,
    required this.budget,
    required this.bank,
  });

  final WorldPaintStats stats;
  final FrameBudget budget;
  final SpriteBank bank;

  @override
  State<_StatsReadout> createState() => _StatsReadoutState();
}

class _StatsReadoutState extends State<_StatsReadout> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stats;
    return Txt(
      tr(
        'paint {0} ms · frame {1} ms · q{2} · {3} sprites · {4} calls · {5} MB',
        [
          s.paintMs.toStringAsFixed(1),
          widget.budget.averageMs.toStringAsFixed(1),
          widget.budget.level,
          s.sprites,
          s.drawCalls,
          (widget.bank.bytesInUse / 1048576).toStringAsFixed(1),
        ],
      ),
      style: const TextStyle(fontSize: 10, color: Color(0xAAFFFFFF)),
    );
  }
}
