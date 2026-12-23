import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/calm_route.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../game/engine/islands.dart';
import '../guide/game_guide.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/txt.dart';
import 'island_ride.dart';
import 'island_art.dart';
import 'island_parts.dart';
import 'island_status.dart';
import 'travel.dart';

/// Every place in one picture (1.6): Driftlight Station in the middle, the
/// town and the islands round it, each with a line on what goes on there.
/// Islands not reached yet are misty shapes with their teaser.
class WorldMapPage extends ConsumerWidget {
  const WorldMapPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(CalmRoute<void>(builder: (_) => const WorldMapPage()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final busiest = PlaceStatus.busiest(g, now);
    final width = MediaQuery.sizeOf(context).width;
    // Two columns need room for words; big text gets one.
    final columns = width / MediaQuery.textScalerOf(context).scale(1) >= 340
        ? 2
        : 1;
    final places = <IslandId?>[null, ...IslandId.values];
    final cards = [
      for (final id in places)
        _PlaceCard(
          id: id,
          here: g.islands.place == id,
          stage: id == null ? IslandStage.open : IslandRules.stage(g, id, now),
          status: PlaceStatus.of(g, id, now),
          onGo: id == null || IslandRules.canTravel(g, id, now)
              ? () => unawaited(travelTo(context, ref, id))
              : null,
        ),
    ];
    Widget row(int a) => columns == 1
        ? Column(children: [cards[a], const SizedBox(height: 10), cards[a + 1]])
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[a]),
                const SizedBox(width: 10),
                Expanded(child: cards[a + 1]),
              ],
            ),
          );
    return Scaffold(
      key: const Key('world-map'),
      backgroundColor: Palette.skyTop,
      appBar: AppBar(
        backgroundColor: Palette.skyTop,
        foregroundColor: Palette.text,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Txt('Where to?', style: baloo(20, weight: 800)),
        ),
        actions: const [
          GuideButton(page: GuidePage.all),
          SizedBox(width: 6),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.skyTop, Color(0xFF2C3E86), Color(0xFF1A2362)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: ReadableWidth(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: Column(
                        children: [
                          row(0),
                          _Station(
                            onReplay: g.islands.visited.isEmpty
                                ? null
                                : () => unawaited(
                                    Navigator.of(context).push(
                                      IslandRide.route(
                                        IslandId.sleepsea,
                                        onArrive: () =>
                                            Navigator.of(context).pop(),
                                      ),
                                    ),
                                  ),
                          ),
                          row(2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (busiest != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: PopButton(
                    key: const Key('go-to-ready'),
                    minWidth: 220,
                    maxWidth: 340,
                    onPressed: () =>
                        unawaited(travelTo(context, ref, busiest.id)),
                    child: const Txt('Go to what’s ready'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({required this.onReplay});
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        const IslandPic('drift_station', height: 92),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(Islands.station, style: baloo(16, weight: 800)),
              Txt(
                'Every boat, bell and gondola leaves from here.',
                style: baloo(14, color: Palette.textDim),
              ),
              if (onReplay != null)
                TextButton.icon(
                  key: const Key('replay-ride'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: onReplay,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: Txt(
                    'Watch the first ride',
                    style: baloo(14, weight: 700),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.id,
    required this.here,
    required this.stage,
    required this.status,
    required this.onGo,
  });

  final IslandId? id;
  final bool here;
  final IslandStage stage;
  final PlaceStatus status;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) {
    final def = id == null ? null : Islands.of(id!);
    final known = stage == IslandStage.ready || stage == IslandStage.open;
    final name = def == null
        ? 'Dream town'
        : known
        ? def.name
        : '?';
    final color = def == null ? Palette.moonGold : Color(def.color);
    return Semantics(
      button: onGo != null,
      label: tr('{0}. {1}', [
        known ? name : 'An island in the mist',
        status.line,
      ]),
      excludeSemantics: true,
      onTap: onGo,
      child: Material(
        color: Palette.card.withValues(alpha: 0.72),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            width: here ? 2.5 : 1.2,
            color: known ? color.withValues(alpha: 0.85) : Palette.locked,
          ),
        ),
        child: InkWell(
          key: Key('place-${id?.name ?? 'town'}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onGo,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Column(
              children: [
                CountBadge(
                  count: status.ready,
                  child: IslandPic(
                    IslandPic.mapName(id),
                    height: 108,
                    silhouette: !known,
                  ),
                ),
                const SizedBox(height: 4),
                Txt(
                  name,
                  textAlign: TextAlign.center,
                  style: baloo(16, weight: 800, height: 1.1),
                ),
                const SizedBox(height: 2),
                Txt(
                  status.line,
                  textAlign: TextAlign.center,
                  style: baloo(14, color: Palette.textDim, height: 1.2),
                ),
                if (here)
                  Txt(
                    'You are here',
                    style: baloo(14, weight: 700, color: Palette.moonGold),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
    return Semantics(
      button: true,
      label: ready == 0 ? tr('Islands') : tr('Islands, {0} waiting', [ready]),
      excludeSemantics: true,
      child: CountBadge(
        count: ready,
        child: GestureDetector(
          key: const Key('islands-button'),
          onTap: () => unawaited(WorldMapPage.open(context)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
            decoration: BoxDecoration(
              color: const Color(0xE61B1842),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF3FA9C9).withValues(alpha: 0.8),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sailing_rounded, color: Color(0xFF6FD3EE)),
                const SizedBox(width: 6),
                Txt('Islands', style: baloo(14, weight: 800)),
              ],
            ),
          ),
        ),
      ),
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
