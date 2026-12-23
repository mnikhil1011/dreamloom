import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';

import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/game_state.dart';
import '../../../game/model/garden_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'garden_parts.dart';

/// The Pollinator: two stars in, a while later a new one out.
class PollinatorSheet extends ConsumerStatefulWidget {
  const PollinatorSheet({super.key, this.pair});

  /// Starts with these two in the bowls.
  final (int, int)? pair;

  @override
  ConsumerState<PollinatorSheet> createState() => _PollinatorSheetState();
}

class _PollinatorSheetState extends ConsumerState<PollinatorSheet> {
  late int? _a = widget.pair?.$1;
  late int? _b = widget.pair?.$2;

  void _pick(int kind) => setState(() {
    if (_a == kind) {
      _a = _b;
      _b = null;
    } else if (_b == kind) {
      _b = null;
    } else if (_a == null) {
      _a = kind;
    } else {
      _b = kind;
    }
  });

  Future<void> _open(int basin) async {
    final c = ref.read(gameProvider.notifier);
    final cross = GardenRules.of(c.game).crosses[basin]!;
    final got = c.openCross(basin);
    if (got == null || !mounted) return;
    await showGameDialog<void>(
      context,
      (_) => RevealDialog(
        a: cross.a,
        b: cross.b,
        kind: got.kind,
        isNew: got.isNew,
        seeds: got.seeds,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = GardenRules.of(g);
    final a = _a;
    final b = _b;
    final block = a == null || b == null
        ? null
        : GardenRules.crossBlock(g, a, b, c.now);
    final child = a == null || b == null ? null : Stargarden.childOf(a, b);
    final tips = GardenRules.withinReach(s).toList()
      // What can be done right now comes first.
      ..sort((x, y) => _missing(g, x).compareTo(_missing(g, y)));
    final kinds = [
      for (final k in s.known)
        if (GardenRules.hasHouse(s, k)) k,
    ]..sort();
    return IslandSheet(
      id: 'cross',
      title: 'Pollinator',
      help: 'crosses',
      children: [
        for (var i = 0; i < GardenRules.basins(s); i++)
          if (s.crosses[i] case final cross?)
            _Basin(basin: i, cross: cross, onOpen: () => unawaited(_open(i))),
        if (GardenRules.freeBasin(s) != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _Bowl(kind: a, id: 'a', onTap: _pick),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.add_rounded, color: Palette.text),
              ),
              Expanded(
                child: _Bowl(kind: b, id: 'b', onTap: _pick),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.arrow_forward_rounded, color: Palette.text),
              ),
              Expanded(
                child: _Bowl(
                  kind: child,
                  id: 'child',
                  known: child != null && s.known.contains(child),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Txt(
            _words(s, a, b, child, block, c.now),
            key: const Key('cross-words'),
            textAlign: TextAlign.center,
            style: baloo(15, weight: 700),
          ),
          const SizedBox(height: 6),
          WideButton(
            key: const Key('cross-go'),
            color: gardenPink,
            text: 'Cross these two',
            onPressed: block == CrossBlock.none
                ? () {
                    c.crossStars(a!, b!);
                    setState(() => _a = _b = null);
                  }
                : null,
          ),
          if (tips.isNotEmpty) ...[
            const IslandHeading('A new star is near'),
            for (final k in tips.take(3))
              _Tip(
                kind: k,
                state: s,
                onTry: () => setState(() {
                  final (x, y) = Stargarden.parents[k]!;
                  _a = x;
                  _b = y;
                }),
              ),
          ],
          const IslandHeading('Your stars'),
          Txt(
            'A cross uses one of each. Harvest more in the garden.',
            style: baloo(14, color: Palette.textDim),
          ),
          const SizedBox(height: 6),
          StarWrap(
            children: [
              for (final k in kinds)
                StarTile(
                  key: Key('pick-$k'),
                  kind: k,
                  label: 'x${s.starsOf(k)}',
                  dim: s.starsOf(k) == 0,
                  selected: k == a || k == b,
                  onTap: () => _pick(k),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static int _missing(GameState game, int k) {
    final s = GardenRules.of(game);
    final (a, b) = Stargarden.parents[k]!;
    return (s.starsOf(a) > 0 ? 0 : 1) + (s.starsOf(b) > 0 ? 0 : 1);
  }

  static String _words(
    GardenState s,
    int? a,
    int? b,
    int? child,
    CrossBlock? block,
    DateTime now,
  ) {
    if (a == null || b == null) return tr('Pick two stars to cross');
    return switch (block!) {
      CrossBlock.noPair => tr('These two only make eyes at each other.'),
      CrossBlock.noHouse => tr('That would need the {0}’ greenhouse.', [
        tr(Stargarden.families[Stargarden.familyOf(child!)].name),
      ]),
      CrossBlock.needsPearl ||
      CrossBlock.needsShower ||
      CrossBlock.needsSeason => needText(child!)!,
      CrossBlock.noStar => tr('Harvest one of each first.'),
      CrossBlock.busy => tr('The Pollinator is busy.'),
      CrossBlock.none => tr('{0} Ready in {1}.', [
        s.known.contains(child!)
            ? tr('More {0} seeds.', [tr(Stargarden.nameOf(child))])
            : tr('Something new!'),
        formatDuration(
          Duration(
            seconds: Stargarden.crossSeconds(child, first: s.crossed == 0),
          ),
        ),
      ]),
    };
  }
}

class _Bowl extends StatelessWidget {
  const _Bowl({
    required this.kind,
    required this.id,
    this.known = true,
    this.onTap,
  });

  final int? kind;
  final String id;
  final bool known;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final k = kind;
    if (k != null) {
      return StarTile(
        key: Key('bowl-$id'),
        kind: k,
        known: known,
        size: 60,
        selected: onTap != null,
        label: known ? Stargarden.nameOf(k) : 'A new star!',
        onTap: onTap == null ? null : () => onTap!(k),
      );
    }
    return Container(
      key: Key('bowl-$id'),
      height: 92,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Text('?', style: baloo(26, color: Palette.textDim)),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.kind, required this.state, required this.onTry});

  final int kind;
  final GardenState state;
  final VoidCallback onTry;

  @override
  Widget build(BuildContext context) {
    final (a, b) = Stargarden.parents[kind]!;
    final need = needText(kind);
    return Padding(
      key: Key('tip-$kind'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          IslandPic(starPic(kind), height: 40, silhouette: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  '${tr(Stargarden.nameOf(a))} + ${tr(Stargarden.nameOf(b))}',
                  style: baloo(15, weight: 700, height: 1.15),
                ),
                if (need != null)
                  Txt(need, style: baloo(14, color: Palette.moonGold)),
              ],
            ),
          ),
          PopButton(
            key: Key('try-$kind'),
            minWidth: 64,
            color: gardenPink,
            semanticLabel: tr('Try {0} and {1}', [
              tr(Stargarden.nameOf(a)),
              tr(Stargarden.nameOf(b)),
            ]),
            onPressed: onTry,
            child: const Txt('Try'),
          ),
        ],
      ),
    );
  }
}

/// A cross under way, or one that waits to be opened.
class _Basin extends ConsumerWidget {
  const _Basin({
    required this.basin,
    required this.cross,
    required this.onOpen,
  });

  final int basin;
  final GardenCross cross;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(gameProvider.notifier).now;
    final left = GardenRules.crossLeft(cross, now);
    final done = left == Duration.zero;
    return Container(
      key: Key('basin-$basin'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Palette.cardHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done ? Palette.moonGold : const Color(0x33FFFFFF),
          width: done ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          IslandPic(starPic(cross.a), height: 44),
          IslandPic(starPic(cross.b), height: 44),
          const SizedBox(width: 10),
          Expanded(
            child: done
                ? PopButton(
                    key: Key('basin-open-$basin'),
                    minWidth: double.infinity,
                    maxWidth: double.infinity,
                    onPressed: onOpen,
                    child: const Txt('See what grew!'),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SoftBar(
                        value: cross.seconds == 0
                            ? 1
                            : 1 - left.inMilliseconds / (cross.seconds * 1000),
                        color: gardenPink,
                        height: 10,
                      ),
                      const SizedBox(height: 3),
                      Txt(
                        tr('Ready in {0}', [formatDuration(left)]),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The show: two stars meet, a flash, and what came of it.
class RevealDialog extends StatefulWidget {
  const RevealDialog({
    super.key,
    required this.a,
    required this.b,
    required this.kind,
    required this.isNew,
    required this.seeds,
  });

  final int a;
  final int b;
  final int kind;
  final bool isNew;
  final int seeds;

  @override
  State<RevealDialog> createState() => _RevealDialogState();
}

class _RevealDialogState extends State<RevealDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_show.isAnimating || _show.isCompleted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _show.value = 1;
    } else {
      unawaited(_show.forward());
    }
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final family = Stargarden.families[Stargarden.familyOf(widget.kind)];
    return GameDialog(
      key: const Key('reveal'),
      title: widget.isNew ? 'A star nobody has seen!' : 'More seeds',
      centreActions: true,
      content: GestureDetector(
        // A tap skips to the end.
        onTap: () => _show.value = 1,
        child: AnimatedBuilder(
          animation: _show,
          builder: (context, _) {
            final t = _show.value;
            final meet = Curves.easeInOut.transform((t / 0.45).clamp(0, 1));
            final out = ((t - 0.5) / 0.35).clamp(0.0, 1.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 300,
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RaysPainter(t, Color(family.color)),
                        ),
                      ),
                      if (t < 0.5) ...[
                        for (final (kind, side) in [
                          (widget.a, -1.0),
                          (widget.b, 1.0),
                        ])
                          Transform.translate(
                            offset: Offset(
                              side * 92 * (1 - meet),
                              -30 * math.sin(meet * math.pi),
                            ),
                            child: Transform.rotate(
                              angle: side * meet * 1.4,
                              child: IslandPic(starPic(kind), height: 74),
                            ),
                          ),
                      ] else
                        Transform.scale(
                          scale: Curves.elasticOut.transform(out),
                          child: IslandPic(starPic(widget.kind), height: 132),
                        ),
                    ],
                  ),
                ),
                Opacity(
                  opacity: out,
                  child: Column(
                    children: [
                      Txt(
                        Stargarden.nameOf(widget.kind),
                        key: const Key('reveal-name'),
                        textAlign: TextAlign.center,
                        style: baloo(22, weight: 800),
                      ),
                      Txt(
                        family.name,
                        style: baloo(
                          14,
                          weight: 700,
                          color: Color(family.color),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Txt(
                        widget.isNew
                            ? tr('+{0} seeds and +2 stars', [widget.seeds])
                            : tr('+{0} seeds', [widget.seeds]),
                        style: baloo(15, weight: 700),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        PopButton(
          key: const Key('reveal-ok'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Txt('Wonderful!'),
        ),
      ],
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (t > 0.42) {
      final a = ((t - 0.42) / 0.12).clamp(0.0, 1.0);
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(t * 1.2);
      final p = Paint()..color = color.withValues(alpha: 0.22 * a);
      for (var i = 0; i < 10; i++) {
        canvas
          ..drawPath(
            Path()
              ..moveTo(0, 0)
              ..lineTo(size.height * 0.62 * a, -13)
              ..lineTo(size.height * 0.62 * a, 13)
              ..close(),
            p,
          )
          ..rotate(math.pi / 5);
      }
      canvas.restore();
    }
    final flash = 1 - ((t - 0.5).abs() / 0.12);
    if (flash > 0) {
      canvas.drawCircle(
        c,
        70 * flash,
        Paint()..color = Colors.white.withValues(alpha: 0.85 * flash),
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.t != t;
}
