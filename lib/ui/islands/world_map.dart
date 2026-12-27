import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/engine/seeded.dart';
import '../widgets/bounce.dart';
import '../widgets/bubble.dart';
import '../widgets/calm_route.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/saga.dart';
import '../../game/engine/trade.dart';
import '../screens/whats_next_sheet.dart';
import '../guide/game_guide.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/town_dock.dart';
import '../widgets/txt.dart';
import 'island_ride.dart';
import 'island_art.dart';
import 'island_parts.dart';
import 'island_status.dart';
import 'folk_bubble.dart';
import 'landmark.dart';
import 'saga_scene.dart';
import 'garden/garden_scene.dart' show StarryPainter;
import 'scene/scene_data.g.dart' show islandPics;
import 'scene/scenery.dart';
import 'travel.dart';

/// Every place in one painted sea (1.6.2). The town lies in the middle, the
/// Sleepsea under bright water, the Dunes on a warm coast, the Stargarden
/// on its cloud; Driftlight Station sends a boat between them. Places not
/// reached yet are shapes in the fog. One tap on a place goes there.
class WorldMapPage extends ConsumerWidget {
  const WorldMapPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(CalmRoute<void>(builder: (_) => const WorldMapPage()));

  /// Each place: its spot in the scenery and how wide it is there, as a
  /// part of the picture's width.
  static const Map<IslandId?, (String, double)> places = {
    IslandId.stargarden: ('stargarden', 0.33),
    IslandId.dunes: ('dunes', 0.26),
    null: ('town', 0.33),
    IslandId.sleepsea: ('sleepsea', 0.38),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final busiest = PlaceStatus.busiest(g, now);
    IslandStage stage(IslandId? id) =>
        id == null ? IslandStage.open : IslandRules.stage(g, id, now);
    bool known(IslandId? id) =>
        stage(id) == IslandStage.ready || stage(id) == IslandStage.open;
    void go(IslandId? id) => unawaited(travelTo(context, ref, id));

    return Scaffold(
      key: const Key('world-map'),
      backgroundColor: Palette.skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SceneryStage(
            name: 'world',
            focus: const Offset(0.5, 0.5),
            air: (t) => StarryPainter(t, done: 0, share: 0.12),
            things: (v, time) => [
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: ThreadPainter(time, [
                        for (final id in places.keys)
                          if (known(id))
                            (
                              _thread(v, places[id]!.$1),
                              TradeRules.level(g, id),
                              id == null
                                  ? Palette.moonGold
                                  : Color(Islands.of(id).color),
                            ),
                      ]),
                    ),
                  ),
                ),
              ),
              _GreatLoom(view: v, time: time, level: TradeRules.level(g, null)),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: RoutePainter(time, [
                        for (final id in places.keys)
                          if (known(id)) _way(v, places[id]!.$1),
                      ]),
                    ),
                  ),
                ),
              ),
              _Place(
                view: v,
                time: time,
                spot: 'stargarden',
                width: places[IslandId.stargarden]!.$2,
                id: IslandId.stargarden,
                stage: stage(IslandId.stargarden),
                here: g.islands.place == IslandId.stargarden,
                status: PlaceStatus.of(g, IslandId.stargarden, now),
                onGo: IslandRules.canTravel(g, IslandId.stargarden, now)
                    ? () => go(IslandId.stargarden)
                    : null,
              ),
              _Station(
                view: v,
                onReplay: g.islands.visited.isEmpty
                    ? null
                    : () => unawaited(
                        Navigator.of(context).push(
                          IslandRide.route(
                            IslandId.sleepsea,
                            onArrive: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
              ),
              _Place(
                view: v,
                time: time,
                spot: 'town',
                width: places[null]!.$2,
                id: null,
                stage: IslandStage.open,
                here: g.islands.place == null,
                status: PlaceStatus.of(g, null, now),
                onGo: () => go(null),
              ),
              _Boat(
                view: v,
                time: time,
                routes: [
                  for (final id in const [null, IslandId.sleepsea])
                    if (known(id)) _way(v, places[id]!.$1),
                ],
              ),
              // After the station and the boat, whose tops reach its words on
              // short screens.
              _Place(
                view: v,
                time: time,
                spot: 'dunes',
                width: places[IslandId.dunes]!.$2,
                id: IslandId.dunes,
                stage: stage(IslandId.dunes),
                here: g.islands.place == IslandId.dunes,
                status: PlaceStatus.of(g, IslandId.dunes, now),
                onGo: IslandRules.canTravel(g, IslandId.dunes, now)
                    ? () => go(IslandId.dunes)
                    : null,
              ),
              _Place(
                view: v,
                time: time,
                spot: 'sleepsea',
                width: places[IslandId.sleepsea]!.$2,
                id: IslandId.sleepsea,
                stage: stage(IslandId.sleepsea),
                here: g.islands.place == IslandId.sleepsea,
                status: PlaceStatus.of(g, IslandId.sleepsea, now),
                onGo: IslandRules.canTravel(g, IslandId.sleepsea, now)
                    ? () => go(IslandId.sleepsea)
                    : null,
              ),
            ],
          ),
          SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const Key('map-back'),
                      tooltip: tr('Back'),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xB3140F38),
                        minimumSize: const Size(48, 48),
                      ),
                      color: Palette.text,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Txt(
                            'Where to?',
                            style: baloo(22, weight: 800).copyWith(
                              shadows: const [
                                Shadow(color: Color(0xCC140F38), blurRadius: 8),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: tr('What’s next'),
                      excludeSemantics: true,
                      child: InkResponse(
                        key: const Key('map-next'),
                        radius: 26,
                        onTap: () => WhatsNextSheet.open(context, ref),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: IslandPic('menu_next', height: 40),
                          ),
                        ),
                      ),
                    ),
                    const GuideButton(page: GuidePage.all),
                  ],
                ),
                const Spacer(),
                if (busiest != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: PopButton(
                      key: const Key('go-to-ready'),
                      minWidth: 220,
                      maxWidth: 340,
                      onPressed: () => go(busiest.id),
                      child: const Txt('Go to what’s ready'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The dream thread from the Great Loom down to [spot].
  static Path _thread(SceneView v, String spot) {
    final box = _GreatLoom.box(v);
    final a = Offset(box.center.dx, box.bottom - box.height * 0.22);
    final b = v.at(v.spots(spot).first);
    final bend = Offset(
      a.dx + (b.dx - a.dx) * 0.25,
      a.dy + (b.dy - a.dy) * 0.75,
    );
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, b.dx, b.dy);
  }

  /// The way from the station to [spot], bent like a wake.
  static Path _way(SceneView v, String spot) {
    final a = v.at(v.spots('station').first);
    final b = v.at(v.spots(spot).first);
    final mid = Offset.lerp(a, b, 0.5)!;
    final side = Offset(-(b - a).dy, (b - a).dx) * 0.16;
    final bend = mid + side;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, b.dx, b.dy);
  }
}

/// The Great Loom on its cloud (1.9): it weaves the night, and a thread
/// runs from it to every place. Hour sand mends it.
class _GreatLoom extends StatelessWidget {
  const _GreatLoom({
    required this.view,
    required this.time,
    required this.level,
  });

  final SceneView view;
  final ValueNotifier<double> time;
  final int level;

  static String picture(int level) => level >= 20
      ? 'great_loom_2'
      : level >= 5
      ? 'great_loom_1'
      : 'great_loom_0';

  static Rect box(SceneView v) {
    final p = islandPics['great_loom_0']!;
    return StandPic.box(
      'great_loom_0',
      Offset(v.size.width * 0.745, v.size.height * 0.262),
      v.size.width * 0.265 / p.$1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = box(view);
    return Positioned.fromRect(
      rect: r,
      child: Bob(
        time: time,
        phase: 3,
        reach: 4,
        pace: 0.6,
        child: Builder(
          builder: (context) => Semantics(
            button: true,
            label: tr(Trade.landmarkOf(null).name),
            child: GestureDetector(
              key: const Key('great-loom'),
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(
                showBubble<bool>(
                  context,
                  at: globalRect(context),
                  builder: (_) => const LandmarkBubble(null),
                ).then((mend) {
                  if ((mend ?? false) && context.mounted) {
                    ProviderScope.containerOf(
                      context,
                      listen: false,
                    ).read(gameProvider.notifier).raiseLandmark(null);
                  }
                }),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  IslandPic(picture(level), height: r.height),
                  const Positioned(bottom: -14, child: LandmarkMedal(null)),
                  Positioned(
                    top: r.height * 0.1,
                    child: Consumer(
                      builder: (context, ref, _) =>
                          ref.watch(
                            gameProvider.select(
                              (m) => SagaRules.tells(m.game!, null),
                            ),
                          )
                          ? StoryBalloon(
                              key: const Key('story-loom'),
                              label: tr('A story at the Great Loom'),
                              onTap: () =>
                                  unawaited(SagaPage.playWaiting(context, ref)),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dream threads: frayed and pale at first, then brighter and thicker
/// with each level of the landmark they feed. Light runs down them.
class ThreadPainter extends CustomPainter {
  ThreadPainter(this.time, this.threads) : super(repaint: time);

  final ValueNotifier<double> time;

  /// The way, the landmark's level and the colour of each.
  final List<(Path, int, Color)> threads;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 460;
    for (final (path, level, color) in threads) {
      final m = path.computeMetrics().first;
      final whole = math.min(1.0, level / 30);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      if (level == 0) {
        // Only bits of it are left.
        p
          ..strokeWidth = 1.4 * u
          ..color = color.withValues(alpha: 0.45);
        for (var d = 0.0; d < m.length; d += 15 * u) {
          canvas.drawPath(m.extractPath(d, d + 6 * u), p);
        }
        continue;
      }
      canvas
        ..drawPath(
          path,
          p
            ..strokeWidth = (5 + 5 * whole) * u
            ..color = color.withValues(alpha: 0.16 + 0.12 * whole),
        )
        ..drawPath(
          path,
          p
            ..strokeWidth = (1.6 + 1.6 * whole) * u
            ..color = Color.lerp(
              color,
              Colors.white,
              0.45,
            )!.withValues(alpha: 0.85),
        );
      final gap = m.length / (1 + (3 * whole).round());
      for (var d = (time.value * 26 * u) % gap; d < m.length; d += gap) {
        final at = m.getTangentForOffset(d)!.position;
        canvas
          ..drawCircle(at, 5 * u, Paint()..color = color.withValues(alpha: 0.4))
          ..drawCircle(at, 2.2 * u, Paint()..color = const Color(0xFFFFFFFF));
      }
    }
  }

  @override
  bool shouldRepaint(ThreadPainter old) => true;
}

/// Dots of light that flow from the station to every place.
class RoutePainter extends CustomPainter {
  RoutePainter(this.time, this.routes) : super(repaint: time);

  final ValueNotifier<double> time;
  final List<Path> routes;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    final r = size.width * 0.0055;
    for (final route in routes) {
      final m = route.computeMetrics().first;
      final gap = size.width * 0.034;
      for (var d = (time.value * 9) % gap; d < m.length; d += gap) {
        final at = m.getTangentForOffset(d)!.position;
        final a = math.sin(d / m.length * math.pi);
        p.color = const Color(0xFFFFE9B0).withValues(alpha: 0.22 * a);
        canvas.drawCircle(at, r * 2.4, p);
        p.color = const Color(0xFFFFF6DC).withValues(alpha: 0.95 * a);
        canvas.drawOval(
          Rect.fromCenter(center: at, width: r * 2.4, height: r * 1.6),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(RoutePainter old) =>
      old.time != time || old.routes.length != routes.length;
}

/// The Dream Boat on its rounds.
class _Boat extends StatelessWidget {
  const _Boat({required this.view, required this.time, required this.routes});

  final SceneView view;
  final ValueNotifier<double> time;
  final List<Path> routes;

  @override
  Widget build(BuildContext context) {
    final w = view.size.width * 0.12;
    return Positioned(
      left: 0,
      top: 0,
      child: IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: time,
          child: RepaintBoundary(child: IslandPic('dream_boat', height: w)),
          builder: (_, t, child) {
            // Out and home again, one place after the other.
            const trip = 26.0;
            final turn = t + trip * 0.2;
            final m = routes[(turn ~/ trip) % routes.length]
                .computeMetrics()
                .first;
            final part = (turn % trip) / trip;
            final there = part < 0.5 ? part * 2 : 2 - part * 2;
            final on = m.getTangentForOffset(
              m.length * (0.16 + 0.42 * Curves.easeInOut.transform(there)),
            )!;
            final right = (on.vector.dx > 0) == (part < 0.5);
            return Transform.translate(
              offset: on.position - Offset(w / 2, w * 0.8),
              child: Transform.rotate(
                angle: math.sin(t * 1.7) * 0.05,
                child: Transform.flip(flipX: !right, child: child),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A dark pill that reads on any picture.
class _Label extends StatelessWidget {
  const _Label({required this.child, this.border});
  final Widget child;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xD9171340),
      borderRadius: BorderRadius.circular(16),
      border: border == null ? null : Border.all(color: border!, width: 1.6),
    ),
    child: child,
  );
}

class _Station extends StatelessWidget {
  const _Station({required this.view, required this.onReplay});
  final SceneView view;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final at = view.at(view.spots('station').first);
    final p = islandPics['drift_station']!;
    final scale = view.size.width * 0.21 / p.$1;
    final box = StandPic.box('drift_station', at, scale);
    return Positioned.fromRect(
      rect: box,
      child: Builder(
        builder: (context) => Semantics(
          button: true,
          label: tr(Islands.station),
          child: GestureDetector(
            key: const Key('map-station'),
            behavior: HitTestBehavior.opaque,
            onTap: () => unawaited(
              showBubble<void>(
                context,
                at: globalRect(context),
                builder: (bubble) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BubbleHead(
                      picture: IslandPic('drift_station', height: 58),
                      title: Islands.station,
                      line: 'Every boat, bell and gondola leaves from here.',
                    ),
                    if (onReplay != null) ...[
                      const SizedBox(height: 8),
                      WideButton(
                        key: const Key('replay-ride'),
                        text: 'Watch the first ride',
                        color: Palette.moonGold,
                        onPressed: () {
                          Navigator.of(bubble).pop();
                          onReplay!();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            child: IslandPic('drift_station', height: box.height),
          ),
        ),
      ),
    );
  }
}

/// One place in the sea: its picture, its name and what goes on there.
class _Place extends StatelessWidget {
  const _Place({
    required this.view,
    required this.time,
    required this.spot,
    required this.width,
    required this.id,
    required this.stage,
    required this.here,
    required this.status,
    required this.onGo,
  });

  final SceneView view;
  final ValueNotifier<double> time;
  final String spot;
  final double width;
  final IslandId? id;
  final IslandStage stage;
  final bool here;
  final PlaceStatus status;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) {
    final def = id == null ? null : Islands.of(id!);
    final known = stage == IslandStage.ready || stage == IslandStage.open;
    final hidden = stage == IslandStage.hidden;
    final name = def == null
        ? 'Dream town'
        : known
        ? def.name
        : '?';
    final color = def == null ? Palette.moonGold : Color(def.color);
    final pic = IslandPic.mapName(id);
    final p = islandPics[pic]!;
    final at = view.at(view.spots(spot).first);
    final box = StandPic.box(pic, at, view.size.width * width / p.$1);
    final wide = view.size.width * 0.44;
    final left = (box.center.dx - wide / 2).clamp(
      (view.size.width - view.screen.width) / 2 + 4,
      (view.size.width + view.screen.width) / 2 - wide - 4,
    );
    final tall = math.max(56.0, view.size.height * 0.085);
    // The Stargarden's words stand on its cloud, close to the picture.
    final top = box.bottom - box.height * 0.10;
    final area = Rect.fromLTRB(
      math.min(left, box.left),
      box.top,
      math.max(left + wide, box.right),
      top + tall,
    );
    return Positioned.fromRect(
      rect: area,
      child: Semantics(
        button: onGo != null,
        label: tr('{0}. {1}', [
          known ? name : 'An island in the mist',
          status.line,
        ]),
        excludeSemantics: true,
        onTap: onGo,
        child: Bounce(
          key: Key('place-${id?.name ?? 'town'}'),
          onTap: onGo,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (known && (here || status.ready > 0))
                Positioned(
                  left: box.left - area.left - box.width * 0.2,
                  top: box.top - area.top,
                  width: box.width * 1.4,
                  height: box.height * 1.1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: 0.42),
                          color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: box.left - area.left,
                top: 0,
                width: box.width,
                height: box.height,
                child: Bob(
                  time: time,
                  phase: spot.length.toDouble(),
                  reach: id == IslandId.stargarden ? 5 : 2,
                  pace: 0.8,
                  child: IslandPic(pic, height: box.height, silhouette: !known),
                ),
              ),
              if (!known)
                Positioned(
                  left: box.left - area.left - box.width * 0.25,
                  top: -box.height * 0.05,
                  width: box.width * 1.5,
                  height: box.height * 1.2,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: MistPainter(time, thick: hidden),
                    ),
                  ),
                ),
              if (here)
                Positioned(
                  left: box.center.dx - area.left - 15,
                  top: -20,
                  child: Bob(
                    time: time,
                    reach: 5,
                    pace: 3,
                    child: const Icon(
                      Icons.place_rounded,
                      size: 30,
                      color: Palette.moonGold,
                      shadows: [
                        Shadow(color: Color(0xCC140F38), blurRadius: 6),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: left - area.left,
                top: top - area.top,
                width: wide,
                height: tall,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: Column(
                    children: [
                      CountBadge(
                        count: status.ready,
                        child: _Label(
                          border: here || status.ready > 0
                              ? Palette.moonGold
                              : known
                              ? color.withValues(alpha: 0.8)
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!known) ...[
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 15,
                                  color: Palette.textDim,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Txt(
                                name,
                                style: baloo(16, weight: 800, height: 1.25),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!hidden)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.max(
                              wide,
                              MediaQuery.textScalerOf(context).scale(165),
                            ),
                          ),
                          child: Txt(
                            status.line,
                            textAlign: TextAlign.center,
                            style: baloo(14, weight: 700, height: 1.15)
                                .copyWith(
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xFF140F38),
                                      blurRadius: 5,
                                    ),
                                    Shadow(
                                      color: Color(0xFF140F38),
                                      blurRadius: 9,
                                    ),
                                  ],
                                ),
                          ),
                        ),
                    ],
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

/// Fog that drifts over a place nobody has reached.
class MistPainter extends CustomPainter {
  MistPainter(this.time, {required this.thick}) : super(repaint: time);

  final ValueNotifier<double> time;
  final bool thick;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    for (var i = 0; i < 9; i++) {
      final c = Offset(
        size.width *
            (0.12 +
                0.76 * Seeded.unit(71, i, 1) +
                0.07 * math.sin(t * 0.3 + i * 1.9)),
        size.height * (0.30 + 0.55 * Seeded.unit(71, i, 2)),
      );
      final r = size.width * (0.16 + 0.12 * Seeded.unit(71, i, 3));
      final box = Rect.fromCenter(center: c, width: r * 2.6, height: r * 1.3);
      canvas.drawOval(
        box,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFE4D2FF).withValues(alpha: thick ? 0.62 : 0.42),
              const Color(0x00E4D2FF),
            ],
          ).createShader(box),
      );
    }
  }

  @override
  bool shouldRepaint(MistPainter old) => old.time != time || old.thick != thick;
}

/// The Islands button: the same corner in every place, once the boat
/// sails, with a badge for what waits elsewhere.
class IslandsButton extends ConsumerWidget {
  const IslandsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (shows, ready) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return IslandRules.buttonShows(g)
            ? (true, PlaceStatus.elsewhere(g, c.now))
            : (false, 0);
      }),
    );
    if (!shows) return const SizedBox.shrink();
    return RoundButton(
      key: const Key('islands-button'),
      label: 'Islands',
      icon: const Icon(
        Icons.sailing_rounded,
        size: 28,
        color: Color(0xFFFFF4D6),
      ),
      count: ready,
      onTap: () => unawaited(WorldMapPage.open(context)),
    );
  }
}

/// The way to the other islands at the end of an island's bottom bar.
class IslandsDockButton extends ConsumerWidget {
  const IslandsDockButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (shows, ready) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return IslandRules.buttonShows(g)
            ? (true, PlaceStatus.elsewhere(g, c.now))
            : (false, 0);
      }),
    );
    if (!shows) return const SizedBox.shrink();
    return Expanded(
      child: DockButton(
        key: const Key('islands-button'),
        label: 'Islands',
        count: ready,
        onTap: () => unawaited(WorldMapPage.open(context)),
        picture: const IslandPic('dream_boat', height: 40),
      ),
    );
  }
}
