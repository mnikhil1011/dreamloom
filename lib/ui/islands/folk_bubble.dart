import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/folk.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../../game/engine/folk.dart';
import '../../game/engine/saga.dart';
import '../home/go_to.dart';
import '../home/home_controller.dart';
import '../home/station_cards.dart';
import '../home/town_map.dart';
import '../widgets/bubble.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/fly.dart';
import '../widgets/txt.dart';
import '../world/world_camera.dart';
import 'island_art.dart';
import 'island_parts.dart';
import 'saga_scene.dart';
import 'travel.dart';
import 'world_map.dart';

/// How a favour is shown and explained.
abstract final class FavourWords {
  static String picture(Favour v) => switch (v.kind) {
    FavourKind.cheers => 'menu_face',
    FavourKind.drops => 'props/drop_star_0',
    FavourKind.shows => 'menu_film',
    FavourKind.goods => Trade.goodOf(v.good!).picture,
    FavourKind.dives => 'nautilus_bell_1',
    FavourKind.trips => 'diver_0',
    FavourKind.harvests => 'star_0',
    FavourKind.loads => 'dune_caravan',
    FavourKind.landmark =>
      v.at == null
          ? 'great_loom_2'
          : Trade.goodOf(Trade.landmarkOf(v.at).good).picture,
  };

  /// "3 of 6 dives".
  static String count(Favour v, int have) => switch (v.kind) {
    FavourKind.cheers => tr('{0} of {1} cheers', [have, v.amount]),
    FavourKind.drops => tr('{0} of {1} dreams caught', [have, v.amount]),
    FavourKind.shows => tr('{0} of {1} shows', [have, v.amount]),
    FavourKind.goods => tr('{0} of {1} {2}', [
      have,
      v.amount,
      tr(Trade.goodOf(v.good!).name),
    ]),
    FavourKind.dives => tr('{0} of {1} dives', [have, v.amount]),
    FavourKind.trips => tr('{0} of {1} trips', [have, v.amount]),
    FavourKind.harvests => tr('{0} of {1} stars picked', [have, v.amount]),
    FavourKind.loads => tr('{0} of {1} loads', [have, v.amount]),
    FavourKind.landmark => tr('{0} of {1} new lights', [have, v.amount]),
  };

  /// How it is done, in a few words.
  static String how(Favour v) => switch (v.kind) {
    FavourKind.cheers => 'Tap the workers in town.',
    FavourKind.drops => 'Tap the dreams that float over the town.',
    FavourKind.shows => 'Start a show at the Dream Theater.',
    FavourKind.goods => Trade.goodOf(v.good!).how,
    FavourKind.dives => 'Take the Bell down in the Sleepsea.',
    FavourKind.trips => 'Send the divers out in the Sleepsea.',
    FavourKind.harvests => 'Pick ripe stars in the Stargarden.',
    FavourKind.loads => 'Caravans bring loads home in the Dunes.',
    FavourKind.landmark =>
      v.at == null
          ? 'The Great Loom hangs on the world map.'
          : tr('Tap the round picture on {0}.', [
              tr(Trade.landmarkOf(v.at).name),
            ]),
  };
}

/// The bubble over somebody's head (1.9): what they would like, a golden
/// tick once it is done, a small heart while they are content.
class FolkBubble extends ConsumerWidget {
  const FolkBubble(this.who, {super.key});

  final Folk who;

  static const double size = 56;

  static Future<void> open(BuildContext context, Folk who, Rect at) =>
      showBubble<void>(context, at: at, builder: (_) => FolkCard(who));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(gameProvider.notifier).now.millisecondsSinceEpoch;
    final (mood, favour, story) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          FolkRules.mood(g, who, now),
          FolkRules.favour(g, who),
          SagaRules.tells(g, who),
        );
      }),
    );
    final name = tr(FolkBook.of(who).name);
    if (story) {
      return StoryBalloon(
        key: Key('story-${who.name}'),
        label: tr('{0} has a story for you', [name]),
        onTap: () => unawaited(SagaPage.playWaiting(context, ref)),
      );
    }
    if (mood == Mood.away) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: switch (mood) {
        Mood.ready => tr('{0} wants to thank you', [name]),
        Mood.wants => tr('{0} has a favour to ask', [name]),
        _ => tr('{0} is happy', [name]),
      },
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('folk-${who.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(open(context, who, globalRect(context))),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: mood == Mood.happy
                ? const _Balloon(
                    width: 30,
                    color: Color(0xCCFFF6EE),
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: Color(0xFFFF7FA8),
                    ),
                  )
                : _Hop(
                    on: mood == Mood.ready,
                    child: _Balloon(
                      width: 48,
                      color: mood == Mood.ready
                          ? Palette.moonGold
                          : const Color(0xFFFFF8F0),
                      tick: mood == Mood.ready,
                      child: SizedBox.square(
                        dimension: 34,
                        child: FittedBox(
                          child: IslandPic(
                            FavourWords.picture(favour),
                            height: 34,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The season's story waits here: a golden balloon with a book in it.
class StoryBalloon extends StatelessWidget {
  const StoryBalloon({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox.square(
        dimension: FolkBubble.size,
        child: Center(
          child: _Hop(
            on: true,
            child: _Balloon(
              width: 50,
              color: Palette.moonGold,
              child: SizedBox.square(
                dimension: 38,
                child: FittedBox(child: IslandPic('menu_book', height: 38)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A round speech balloon with a tail.
class _Balloon extends StatelessWidget {
  const _Balloon({
    required this.width,
    required this.color,
    required this.child,
    this.tick = false,
  });

  final double width;
  final Color color;
  final Widget child;
  final bool tick;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BalloonPainter(color),
    child: SizedBox(
      width: width,
      height: width * 1.1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: width * 0.92,
            child: Center(child: child),
          ),
          if (tick)
            const Positioned(
              right: -5,
              top: -4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF2FA56B),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded, size: 19, color: Colors.white),
              ),
            ),
        ],
      ),
    ),
  );
}

class _BalloonPainter extends CustomPainter {
  const _BalloonPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, w * 0.92),
          Radius.circular(w * 0.42),
        ),
      );
    final tail = Path()
      ..moveTo(w * 0.36, w * 0.85)
      ..lineTo(w * 0.44, w * 1.1)
      ..lineTo(w * 0.62, w * 0.85)
      ..close();
    final all = Path.combine(PathOperation.union, path, tail);
    canvas
      ..drawPath(
        all.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x66050418)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(all, Paint()..color = color)
      ..drawPath(
        all,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x733B2D80),
      );
  }

  @override
  bool shouldRepaint(_BalloonPainter old) => old.color != color;
}

/// Hops softly while [on]; still when the phone asks for less motion.
class _Hop extends StatefulWidget {
  const _Hop({required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  State<_Hop> createState() => _HopState();
}

class _HopState extends State<_Hop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  void _run() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.on && !still) {
      if (!_c.isAnimating) unawaited(_c.repeat());
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_Hop old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => Transform.translate(
      offset: Offset(
        0,
        _c.value > 0.5 ? 0 : -7 * math.sin(_c.value * 2 * math.pi),
      ),
      child: child,
    ),
    child: widget.child,
  );
}

/// What somebody says when tapped: the favour and how far it is, one
/// button, and their thanks.
class FolkCard extends ConsumerStatefulWidget {
  const FolkCard(this.who, {super.key});
  final Folk who;

  @override
  ConsumerState<FolkCard> createState() => _FolkCardState();
}

class _FolkCardState extends ConsumerState<FolkCard> {
  /// The favour just thanked for, and the keepsake it finished.
  Favour? _thanked;
  FolkChapter? _kept;
  final _button = GlobalKey();

  Folk get who => widget.who;

  void _finish() {
    final g = ref.read(gameProvider).game!;
    final c = ref.read(gameProvider.notifier);
    final favour = FolkRules.favour(g, who);
    final reward = FolkRules.reward(g, who);
    final chapter = FolkRules.lastOfChapter(g, who)
        ? FolkRules.chapter(g, who)?.$1
        : null;
    final from = _button.currentContext ?? context;
    if (!c.finishFavour(who)) return;
    flyReward(from, stars: reward.stars, shards: reward.shards);
    setState(() {
      _thanked = favour;
      _kept = chapter;
    });
  }

  void _go(Favour v) {
    if (v.kind == FavourKind.landmark && v.at == null) {
      final nav = Navigator.of(context)..pop();
      unawaited(WorldMapPage.open(nav.context));
      return;
    }
    final here = ref.read(gameProvider).game!.islands.place;
    if (v.kind == FavourKind.shows) {
      Navigator.of(context).pop();
      goToStation(ref, const StationRef.venue('theater'));
    } else if (v.place != here) {
      unawaited(travelTo(context, ref, v.place));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final def = FolkBook.of(who);
    final now = ref.read(gameProvider.notifier).now.millisecondsSinceEpoch;
    final (mood, favour, have, reward, chapter, done, here) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          FolkRules.mood(g, who, now),
          FolkRules.favour(g, who),
          FolkRules.have(g, who),
          FolkRules.reward(g, who),
          FolkRules.chapter(g, who),
          FolkRules.of(g, who).done,
          g.islands.place,
        );
      }),
    );
    final thanked = _thanked;
    final ready = thanked == null && mood == Mood.ready;
    final wants = thanked == null && (ready || mood == Mood.wants);
    final says =
        thanked?.thanks ??
        (wants ? favour.asks : def.hums[done % def.hums.length]);
    return Column(
      key: const Key('folk-card'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BubbleHead(
          picture: IslandPic(
            def.picture.startsWith('islands/')
                ? def.picture.substring(8)
                : def.picture,
            height: 60,
          ),
          title: def.name,
          line: def.trait,
        ),
        const SizedBox(height: 8),
        Txt(says, key: const Key('folk-says'), style: baloo(17, weight: 700)),
        if (_kept case final kept?) ...[
          const SizedBox(height: 8),
          Center(child: IslandPic(kept.keepsake, height: 110)),
          Txt(
            kept.name,
            textAlign: TextAlign.center,
            style: baloo(16, weight: 800, color: Palette.moonGold),
          ),
        ],
        if (wants) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: FittedBox(
                  child: IslandPic(FavourWords.picture(favour), height: 44),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      FavourWords.count(favour, have),
                      style: baloo(15, weight: 700),
                    ),
                    const SizedBox(height: 3),
                    SoftBar(
                      value: have / favour.amount,
                      color: Palette.moonGold,
                      height: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              RewardChips(reward),
              if (chapter case (final c, final n))
                Semantics(
                  label: tr('{0}: {1} of {2}', [
                    tr(c.name),
                    n,
                    c.favours.length,
                  ]),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < c.favours.length; i++)
                        Icon(
                          i < n
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 17,
                          color: const Color(0xFFFF9CBE),
                        ),
                      const SizedBox(width: 4),
                      IslandPic(
                        c.keepsake,
                        height: 34,
                        silhouette: true,
                        mist: const Color(0xFF9C8CE0),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (ready)
            KeyedSubtree(
              key: _button,
              child: WideButton(
                key: const Key('folk-done'),
                color: Palette.moonGold,
                text: 'All done!',
                onPressed: _finish,
              ),
            )
          else ...[
            Txt(
              FavourWords.how(favour),
              textAlign: TextAlign.center,
              style: baloo(15, color: Palette.textDim),
            ),
            if (favour.place != here ||
                favour.kind == FavourKind.shows ||
                (favour.kind == FavourKind.landmark && favour.at == null)) ...[
              const SizedBox(height: 8),
              WideButton(
                key: const Key('folk-go'),
                color: Palette.moonGold,
                text: 'Go',
                onPressed: () => _go(favour),
              ),
            ],
          ],
        ],
      ],
    );
  }
}

/// The bubbles of the town's own folk, over the map.
class TownFolk extends ConsumerWidget {
  const TownFolk({super.key, required this.home});
  final HomeController home;

  /// Where the tail of each bubble points.
  static final Map<Folk, WorldPoint> spots = {
    Folk.dewey: const WorldPoint(-0.6, 1.1, 0.6),
    Folk.pell: WorldPoint(TownMap.post.x - 1.0, TownMap.post.z + 0.8, 1.25),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(gameProvider.notifier).now.millisecondsSinceEpoch;
    final who = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return [
          for (final f in spots.keys)
            if (FolkRules.mood(g, f, now) != Mood.away || SagaRules.tells(g, f))
              f.name,
        ].join(',');
      }),
    );
    if (who.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: Listenable.merge([home, home.camera]),
        builder: (context, _) {
          // An open card has the floor.
          if (home.selected != null) return const SizedBox.shrink();
          return Stack(
            children: [
              for (final MapEntry(key: f, value: at) in spots.entries)
                if (home.camera.toScreen(at) case final p
                    when p.dx > 0 &&
                        p.dx < box.maxWidth &&
                        p.dy > 190 &&
                        p.dy < box.maxHeight - 90)
                  Positioned(
                    left: p.dx - FolkBubble.size / 2,
                    top: p.dy - FolkBubble.size,
                    child: FolkBubble(f),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// A keepsake standing in an island's scene, its foot at [foot].
class Keepsake extends StatelessWidget {
  const Keepsake(
    this.picture, {
    super.key,
    required this.foot,
    required this.height,
  });

  final String picture;
  final Offset foot;
  final double height;

  @override
  Widget build(BuildContext context) => Positioned(
    left: foot.dx - height,
    top: foot.dy - height,
    width: height * 2,
    height: height,
    child: IgnorePointer(
      child: Center(child: IslandPic(picture, height: height)),
    ),
  );
}

/// What the folk of [id] have made: the pictures that stand in the scene
/// for good.
List<String> keepsakesAt(WidgetRef ref, IslandId id) => ref
    .watch(
      gameProvider.select(
        (m) => [
          for (final f in Folk.values)
            if (FolkBook.of(f).home == id)
              for (final c in FolkRules.keepsakes(m.game!, f)) c.keepsake,
        ].join(','),
      ),
    )
    .split(',')
    .where((k) => k.isNotEmpty)
    .toList();
