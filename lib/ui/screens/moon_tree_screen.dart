import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/calm_route.dart';
import '../../config/balance.dart';
import 'dialogs.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/moon_tree.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../guide/how_things_work.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/content_widgets.dart';
import '../widgets/ui_zoom.dart';
import '../../ui/widgets/txt.dart';

/// How a node looks.
enum NodeState { owned, available, tooExpensive, locked }

NodeState nodeState(GameState g, SkillNode n) {
  if (g.skills.contains(n.id)) return NodeState.owned;
  if (!SkillRules.reachable(g, n.id) || !SkillRules.treeOpen(g)) {
    return NodeState.locked;
  }
  return g.shards >= n.cost ? NodeState.available : NodeState.tooExpensive;
}

extension BranchLook on SkillBranch {
  String get label => switch (this) {
    SkillBranch.income => 'Income',
    SkillBranch.automation => 'Workshop',
    SkillBranch.lucid => 'Lucid',
    SkillBranch.helpers => 'Helpers',
    SkillBranch.dawn => 'Town',
  };

  Color get color => switch (this) {
    SkillBranch.income => Palette.moonGold,
    SkillBranch.automation => const Color(0xFF39D3A6),
    SkillBranch.lucid => const Color(0xFFC86BFA),
    SkillBranch.helpers => const Color(0xFFFF9FC8),
    SkillBranch.dawn => const Color(0xFF7FB2FF),
  };

  IconData get icon => switch (this) {
    SkillBranch.income => Icons.auto_awesome_rounded,
    SkillBranch.automation => Icons.precision_manufacturing_rounded,
    SkillBranch.lucid => Icons.visibility_rounded,
    SkillBranch.helpers => Icons.style_rounded,
    SkillBranch.dawn => Icons.home_work_rounded,
  };
}

/// Where each node sits: 5 branch columns, 7 tier rows (tier 1 at the
/// bottom, where the trunk is). Two nodes of one branch and tier stack.
class TreeLayout {
  TreeLayout(this.width) {
    var y = bottomPad;
    for (var t = 1; t <= 7; t++) {
      var slots = 1;
      for (final b in SkillBranch.values) {
        slots = math.max(slots, _cell(b, t).length);
      }
      rowTop[t] = y;
      for (final b in SkillBranch.values) {
        final cell = _cell(b, t);
        for (var k = 0; k < cell.length; k++) {
          // Rows are built bottom-up: the first node of a cell is lowest.
          centres[cell[k].id] = Offset(
            (b.index + 0.5) * colWidth,
            y + (k + 0.5) * slotHeight + labelHeight / 2,
          );
        }
      }
      y += slots * slotHeight;
    }
    height = y + topPad;
  }

  static const double slotHeight = 96;
  static const double labelHeight = 30;
  static const double bottomPad = 70;
  static const double topPad = 70;

  final double width;
  late final double height;
  final Map<int, double> rowTop = {};

  /// Disc centre of each node, measured from the bottom of the tree.
  final Map<String, Offset> centres = {};

  double get colWidth => width / SkillBranch.values.length;

  double get disc => math.min(46, colWidth * 0.62);

  static List<SkillNode> _cell(SkillBranch b, int tier) => [
    for (final n in MoonTree.nodes)
      if (n.branch == b && n.tier == tier) n,
  ];

  /// [centres] flipped to top-down screen coordinates.
  Offset at(String id) {
    final c = centres[id]!;
    return Offset(c.dx, height - c.dy);
  }
}

/// The Moon Tree: 37 perks in 5 branches over 7 tiers, bought with dream
/// shards. Tap a node for its effect and cost.
class MoonTreeScreen extends ConsumerStatefulWidget {
  const MoonTreeScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    CalmRoute<void>(builder: (_) => const UiZoom(child: MoonTreeScreen())),
  );

  @override
  ConsumerState<MoonTreeScreen> createState() => _MoonTreeScreenState();
}

class _MoonTreeScreenState extends ConsumerState<MoonTreeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  String? _burstAt;

  bool get _motion => !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  Future<void> _openNode(SkillNode n) async {
    final bought = await showGameSheet<bool>(
      context,
      (_) => SkillDetailSheet(node: n),
    );
    if (bought == true && mounted) {
      setState(() => _burstAt = n.id);
      if (_motion) {
        _burst.forward(from: 0);
      } else {
        _burst.value = 1;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final owned = g.skills.length;
    final open = SkillRules.treeOpen(g);
    final full = owned >= MoonTree.nodes.length;
    return Scaffold(
      key: const Key('moon-tree'),
      backgroundColor: Palette.skyTop,
      appBar: AppBar(
        backgroundColor: Palette.skyTop,
        foregroundColor: Palette.text,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Txt('Moon Tree', style: baloo(20, weight: 800)),
        ),
        actions: [
          const HowToButton('moon_tree'),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: ShardAmount(
                g.shards,
                size: 18,
                textKey: const Key('tree-shards'),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ReadableWidth(
          child: Column(
            children: [
              ShrinkToFit(
                maxFraction: 0.25,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    children: [
                      Txt(
                        full
                            ? tr('In full bloom · {0} Moonlit ranks', [
                                SkillRules.totalRanks(g),
                              ])
                            : open
                            ? tr(
                                '{0} of {1} grown · {2} shards to bloom fully',
                                [
                                  owned,
                                  MoonTree.nodes.length,
                                  SkillRules.shardsToComplete(g),
                                ],
                              )
                            : tr('The Moon Tree opens at Town Level {0}.', [
                                MoonTree.unlockLevel,
                              ]),
                        key: const Key('tree-summary'),
                        textAlign: TextAlign.center,
                        style: baloo(14, color: Palette.textDim),
                      ),
                      const SizedBox(height: 6),
                      SoftBar(value: owned / MoonTree.nodes.length),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          for (final b in SkillBranch.values)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(b.icon, size: 14, color: b.color),
                                const SizedBox(width: 3),
                                Txt(
                                  b.label,
                                  style: baloo(14, weight: 700, color: b.color),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (SkillBranch.values.any((b) => SkillRules.branchFull(g, b)))
                _RankButton(g: g),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final layout = TreeLayout(box.maxWidth);
                    return SingleChildScrollView(
                      key: const Key('tree-scroll'),
                      reverse: true,
                      // Edge to edge: the trunk sits above the nav bar.
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom,
                      ),
                      child: SizedBox(
                        width: box.maxWidth,
                        height: layout.height,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _TreePainter(layout, g.skills),
                                ),
                              ),
                            ),
                            for (final n in MoonTree.nodes)
                              _positioned(layout, n, g),
                            if (_burstAt != null)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: AnimatedBuilder(
                                    animation: _burst,
                                    builder: (context, _) => CustomPaint(
                                      painter: _BurstPainter(
                                        layout.at(_burstAt!),
                                        _burst.value,
                                        MoonTree.byId[_burstAt!]!.branch.color,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _positioned(TreeLayout layout, SkillNode n, GameState g) {
    final c = layout.at(n.id);
    final w = layout.colWidth - 4;
    return Positioned(
      left: c.dx - w / 2,
      top: c.dy - layout.disc / 2,
      width: w,
      child: _NodeView(
        node: n,
        state: nodeState(g, n),
        disc: layout.disc,
        onTap: () => _openNode(n),
      ),
    );
  }
}

/// Opens the Moonlit ranks, once a branch is fully grown.
class _RankButton extends StatelessWidget {
  const _RankButton({required this.g});

  final GameState g;

  @override
  Widget build(BuildContext context) {
    final ready = SkillBranch.values.any((b) => SkillRules.canRankUp(g, b));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: PopButton(
        key: const Key('open-ranks'),
        semanticLabel: 'Open Moonlit ranks',
        maxWidth: 260,
        color: ready ? Palette.moonGold : Palette.aurora[1],
        onPressed: () => showGameSheet<void>(context, (_) => const RankSheet()),
        child: Txt(ready ? 'Moonlit ranks: one ready' : 'Moonlit ranks'),
      ),
    );
  }
}

/// Moonlit ranks: finished branches keep growing in small steps, for good.
class RankSheet extends ConsumerWidget {
  const RankSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return Column(
      key: const Key('rank-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetTitle(
          'Moonlit ranks',
          picture: IslandPic('menu_rank', height: 64),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8),
            children: [
              ShardAmount(g.shards, size: 20),
              for (final b in SkillBranch.values) ...[
                const SizedBox(height: 8),
                _RankRow(g: g, branch: b),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RankRow extends ConsumerWidget {
  const _RankRow({required this.g, required this.branch});

  final GameState g;
  final SkillBranch branch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final full = SkillRules.branchFull(g, branch);
    final rank = SkillRules.rankOf(g, branch);
    final cost = SkillRules.rankCost(g, branch);
    final step = (MoonTree.rankBonus * 100).round();
    final what = MoonTree.rankPerks[branch]!.$2;
    final left = MoonTree.nodes
        .where((n) => n.branch == branch && !g.skills.contains(n.id))
        .length;
    final short = cost - g.shards;
    return GlowCard(
      key: Key('rank-${branch.name}'),
      glow: SkillRules.canRankUp(g, branch) ? branch.color : null,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Medal(
            color: full ? branch.color : Palette.textDim,
            size: 52,
            child: Icon(
              full ? branch.icon : Icons.lock_outline_rounded,
              color: Palette.text,
              size: 28,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  full
                      ? tr('{0} · rank {1}', [branch.label, rank])
                      : branch.label,
                  style: baloo(16, weight: 800),
                ),
                Txt(
                  full && branch == SkillBranch.helpers
                      // Not +50% → +55%: the share while away has a limit.
                      ? tr('{0} → {1} of your earnings while away', [
                          for (final r in [rank, rank + 1])
                            VenueRules.shareText(
                              Economy.offlineShare(
                                g.copyWith(
                                  moonRanks: {...g.moonRanks, branch.name: r},
                                ),
                              ),
                            ),
                        ])
                      : full
                      ? tr('+{0}% → +{1}% {2}', [
                          step * rank,
                          step * (rank + 1),
                          what,
                        ])
                      : tr('Grow {0} more {1}', [
                          left,
                          left == 1 ? 'skill' : 'skills',
                        ]),
                  style: baloo(14, color: Palette.textDim),
                ),
                if (full && short > 0)
                  Txt(
                    tr('Need {0} more shards', [short]),
                    style: baloo(14, weight: 700, color: Palette.textDim),
                  ),
              ],
            ),
          ),
          if (full) ...[
            const SizedBox(width: 8),
            PopButton(
              key: Key('rank-buy-${branch.name}'),
              minWidth: 72,
              color: branch.color,
              semanticLabel: tr('{0} rank {1}, {2} shards', [
                branch.label,
                rank + 1,
                cost,
              ]),
              onPressed: SkillRules.canRankUp(g, branch)
                  ? () async {
                      final ok = await confirmSpend(
                        context,
                        ref,
                        what: tr('{0} rank {1}: +{2}% {3}', [
                          branch.label,
                          rank + 1,
                          step,
                          what,
                        ]),
                        price: tr('{0} moon shards', [cost]),
                        big: cost >= Balance.confirmShards,
                      );
                      if (ok) {
                        ref.read(gameProvider.notifier).buyRank(branch);
                      }
                    }
                  : null,
              child: ShardAmount(cost, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}

class _NodeView extends StatelessWidget {
  const _NodeView({
    required this.node,
    required this.state,
    required this.disc,
    required this.onTap,
  });

  final SkillNode node;
  final NodeState state;
  final double disc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = node.branch.color;
    final (fill, ring, iconColor) = switch (state) {
      NodeState.owned => (color, Palette.windowGlow, Palette.skyTop),
      NodeState.available => (Palette.cardHigh, color, color),
      NodeState.tooExpensive => (
        Palette.card,
        color.withValues(alpha: 0.45),
        color.withValues(alpha: 0.6),
      ),
      NodeState.locked => (
        Palette.locked,
        const Color(0x33F4F1FF),
        const Color(0x55F4F1FF),
      ),
    };
    // Read as "Warm threads, ready to grow, 8 shards", not as the enum
    // name and the label twice.
    final status = switch (state) {
      NodeState.owned => 'grown',
      NodeState.available => tr('ready to grow, {0} shards', [node.cost]),
      NodeState.tooExpensive => tr('needs {0} shards', [node.cost]),
      NodeState.locked => tr('locked, {0} shards', [node.cost]),
    };
    return Semantics(
      button: true,
      label: tr('{0}, {1}', [node.name, status]),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('node-${node.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: disc,
              height: disc,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                border: Border.all(color: ring, width: 2.5),
                boxShadow: [
                  if (state == NodeState.owned || state == NodeState.available)
                    BoxShadow(
                      color: color.withValues(
                        alpha: state == NodeState.owned ? 0.7 : 0.45,
                      ),
                      blurRadius: state == NodeState.owned ? 16 : 10,
                    ),
                ],
              ),
              child: Icon(
                state == NodeState.locked
                    ? Icons.lock_rounded
                    : node.branch.icon,
                size: disc * 0.5,
                color: iconColor,
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: TreeLayout.labelHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Txt(
                      node.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: baloo(
                        11,
                        weight: 700,
                        color: state == NodeState.locked
                            ? Palette.textDim
                            : Palette.text,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (state == NodeState.owned)
                            TextSpan(text: tr('Grown'))
                          else ...[
                            TextSpan(text: '${node.cost} '),
                            iconSpan('cur_shard', size: 11),
                          ],
                        ],
                      ),
                      maxLines: 1,
                      style: baloo(
                        10,
                        weight: 700,
                        color: state == NodeState.available
                            ? Palette.moonGold
                            : Palette.textDim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Night sky, a trunk, and glowing vines between nodes.
class _TreePainter extends CustomPainter {
  _TreePainter(this.layout, this.owned);

  final TreeLayout layout;
  final Set<String> owned;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft stars, the same every time.
    final rng = math.Random(7);
    final star = Paint()..color = Palette.windowGlow.withValues(alpha: 0.5);
    for (var k = 0; k < 70; k++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.5 + rng.nextDouble() * 1.2,
        star,
      );
    }
    // The moon above the crown.
    final moon = Offset(size.width / 2, 34);
    canvas.drawCircle(
      moon,
      40,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Palette.windowGlow.withValues(alpha: 0.35),
            Palette.windowGlow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: moon, radius: 40)),
    );
    canvas.drawCircle(moon, 16, Paint()..color = Palette.windowGlow);
    // The trunk rises from the ground into each branch's first node.
    final ground = Offset(size.width / 2, size.height - 8);
    final trunk = Paint()
      ..color = const Color(0xFF4A3F8C)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(ground, Offset(ground.dx, ground.dy - 40), trunk);
    for (final n in MoonTree.nodes.where((n) => n.requires.isEmpty)) {
      final to = layout.at(n.id);
      final path = Path()
        ..moveTo(ground.dx, ground.dy - 36)
        ..quadraticBezierTo(to.dx, ground.dy - 30, to.dx, to.dy);
      canvas.drawPath(path, trunk..strokeWidth = 6);
    }
    // Vines from each node to what it needs.
    for (final n in MoonTree.nodes) {
      final to = layout.at(n.id);
      for (final r in n.requires) {
        final from = layout.at(r);
        final lit = owned.contains(r);
        final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
        final path = Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(from.dx, mid.dy, to.dx, to.dy);
        if (lit) {
          canvas.drawPath(
            path,
            Paint()
              ..color = n.branch.color.withValues(alpha: 0.35)
              ..strokeWidth = 9
              ..style = PaintingStyle.stroke
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = lit ? n.branch.color : const Color(0xFF3A3478)
            ..strokeWidth = lit ? 3.5 : 3
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.layout.width != layout.width || old.owned != owned;
}

/// A ring and rays bursting from a node that was just bought.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.centre, this.t, this.color);

  final Offset centre;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final fade = 1 - t;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * fade + 1
      ..color = color.withValues(alpha: fade);
    canvas.drawCircle(centre, 20 + 70 * t, ring);
    final ray = Paint()
      ..color = Palette.windowGlow.withValues(alpha: fade)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        centre + d * (24 + 40 * t),
        centre + d * (34 + 60 * t),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.centre != centre;
}

/// A node's effect, cost and Grow button.
class SkillDetailSheet extends ConsumerWidget {
  const SkillDetailSheet({super.key, required this.node});

  final SkillNode node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final state = nodeState(g, node);
    final missing = [
      for (final r in node.requires)
        if (!g.skills.contains(r)) MoonTree.byId[r]!.name,
    ];
    final color = node.branch.color;
    final String status = switch (state) {
      NodeState.owned => 'Grown. This perk is yours for good.',
      NodeState.available => 'Ready to grow.',
      NodeState.tooExpensive => tr(
        'You need {0} more shards. Town Levels, missions and requests give shards.',
        [node.cost - g.shards],
      ),
      NodeState.locked =>
        !SkillRules.treeOpen(g)
            ? tr('The Moon Tree opens at Town Level {0}.', [
                MoonTree.unlockLevel,
              ])
            : tr('Grow {0} first.', [missing.join(' and ')]),
    };
    return Column(
      key: const Key('skill-detail'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetTitle(node.name),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(node.branch.icon, color: color, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Txt(
                        tr('{0} branch · tier {1}', [
                          node.branch.label,
                          node.tier,
                        ]),
                        style: baloo(14, weight: 700, color: color),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Txt(
                  node.description,
                  key: const Key('skill-effect'),
                  style: baloo(17, weight: 700),
                ),
                const SizedBox(height: 10),
                Txt(status, style: baloo(14, color: Palette.textDim)),
                const SizedBox(height: 4),
                Txt(
                  tr('You have {0} shards.', [
                    formatNumber(g.shards.toDouble()),
                  ]),
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ),
          ),
        ),
        // The price and Grow stay in view however big the text is.
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 14, 8, 0),
          child: Row(
            children: [
              ShardAmount(node.cost, size: 18),
              const Spacer(),
              if (state != NodeState.owned)
                PopButton(
                  key: const Key('skill-buy'),
                  semanticLabel: tr('Grow {0}', [node.name]),
                  color: color,
                  onPressed: state == NodeState.available
                      ? () async {
                          final ok = await confirmSpend(
                            context,
                            ref,
                            what: tr('{0}: {1}', [node.name, node.description]),
                            price: tr('{0} moon shards', [node.cost]),
                            big: node.cost >= Balance.confirmShards,
                          );
                          if (!ok || !context.mounted) return;
                          if (ref
                              .read(gameProvider.notifier)
                              .buySkill(node.id)) {
                            Navigator.of(context).pop(true);
                          }
                        }
                      : null,
                  child: const Txt('Grow'),
                )
              else
                const Icon(Icons.check_circle_rounded, color: Palette.moonGold),
            ],
          ),
        ),
      ],
    );
  }
}
