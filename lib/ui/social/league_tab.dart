import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../config/social.dart';
import '../../services/club_data.dart';
import '../islands/garden/garden_parts.dart' show shortLeft;
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'player_look.dart';
import 'player_profile.dart';

/// The week's Dream League: where you stand, who is around you, and what
/// earns points.
class LeagueTab extends ConsumerWidget {
  const LeagueTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(socialProvider.select((s) => s.league));
    if (l == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Txt(
          'Looking up the league…',
          textAlign: TextAlign.center,
          style: baloo(15, weight: 700),
        ),
      );
    }
    return Column(
      key: const Key('league'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Banner(l),
        const SizedBox(height: 8),
        if (l.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Txt(
              'Earn one point to take your seat among twenty.',
              key: const Key('league-start'),
              textAlign: TextAlign.center,
              style: baloo(15, weight: 700),
            ),
          )
        else
          for (final (i, r) in l.rows.indexed) _Row(i + 1, r),
        const _Ways(),
      ],
    );
  }
}

class _Banner extends ConsumerWidget {
  const _Banner(this.l);

  final LeagueInfo l;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = l.tier.clamp(0, Social.tiers.length - 1);
    final (name, color) = Social.tiers[tier];
    final left = l.endsAt.difference(ref.read(gameProvider.notifier).now);
    final top = tier == Social.tiers.length - 1;
    final line = l.rows.isEmpty
        ? null
        : l.zone == LeagueZone.up
        ? (top ? 'You wear the crown so far!' : 'You are moving up!')
        : l.zone == LeagueZone.down
        ? 'A few more points keep you here'
        : l.missing > 0
        ? tr('{0} more points to move up', [l.missing])
        : null;
    return TileCard(
      accent: Color(color),
      lit: l.zone == LeagueZone.up,
      child: Column(
        children: [
          Row(
            children: [
              TierMedal(tier, size: 58),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(name, style: baloo(18, weight: 800, height: 1.15)),
                    Txt(
                      tr('Ends in {0}', [
                        shortLeft(left.isNegative ? Duration.zero : left),
                      ]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              if (l.place > 0)
                Semantics(
                  label: tr('Place {0}', [l.place]),
                  excludeSemantics: true,
                  child: Txt(
                    '#${l.place}',
                    key: const Key('league-place'),
                    style: baloo(26, weight: 800, color: Color(color)),
                  ),
                ),
            ],
          ),
          if (line != null) ...[
            const SizedBox(height: 4),
            Txt(
              line,
              key: const Key('league-line'),
              textAlign: TextAlign.center,
              style: baloo(15, weight: 700, color: Palette.moonGold),
            ),
          ],
          const SizedBox(height: 6),
          SoftBar(
            value: l.dayCap == 0 ? 0 : l.today / l.dayCap,
            color: Color(color),
            height: 8,
          ),
          Txt(
            tr('Today {0} of {1} points', [l.today, l.dayCap]),
            style: baloo(14, color: Palette.textDim),
          ),
        ],
      ),
    );
  }
}

/// The league's sign: a moon with more light the higher it is.
class TierMedal extends StatelessWidget {
  const TierMedal(this.tier, {super.key, this.size = 44});

  final int tier;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(Social.tiers[tier.clamp(0, 5)].$2);
    final icon = const [
      Icons.bed_rounded,
      Icons.lightbulb_rounded,
      Icons.nightlight_round,
      Icons.star_rounded,
      Icons.auto_awesome_rounded,
      Icons.wb_twilight_rounded,
    ][tier.clamp(0, 5)];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.5), const Color(0xFF17143E)],
        ),
        border: Border.all(color: color, width: size * 0.06),
      ),
      child: Icon(icon, size: size * 0.56, color: color),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.place, this.r);

  final int place;
  final LeagueRow r;

  @override
  Widget build(BuildContext context) {
    final card = r.card;
    final edge = switch (r.zone) {
      LeagueZone.up => Palette.aurora.first,
      LeagueZone.down => Palette.danger,
      LeagueZone.stay => Colors.transparent,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: r.me ? const Color(0x40F6C75A) : const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key(r.me ? 'league-me' : 'league-$place'),
          borderRadius: BorderRadius.circular(14),
          onTap: card == null || r.me || card.name.isEmpty
              ? null
              : () => showGameDialog<void>(context, (_) => PlayerProfile(card)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: r.me ? Palette.moonGold : edge.withValues(alpha: 0.5),
                width: r.me ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Txt('$place', style: baloo(16, weight: 800)),
                  ),
                ),
                const SizedBox(width: 4),
                PlayerFace(r.avatar, size: 38, frame: card?.frame ?? 0),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.name.isEmpty)
                        Txt('A dreamer', style: baloo(15, weight: 700))
                      else
                        Text(
                          r.name,
                          style: baloo(15, weight: 700, height: 1.15),
                        ),
                      if (r.folk)
                        Txt(
                          'Dreamfolk',
                          style: baloo(14, height: 1.1, color: Palette.textDim),
                        ),
                    ],
                  ),
                ),
                if (r.zone != LeagueZone.stay)
                  Icon(
                    r.zone == LeagueZone.up
                        ? Icons.keyboard_double_arrow_up_rounded
                        : Icons.keyboard_double_arrow_down_rounded,
                    size: 20,
                    color: edge,
                    semanticLabel: r.zone == LeagueZone.up
                        ? tr('moves up')
                        : tr('moves down'),
                  ),
                const SizedBox(width: 4),
                Txt('${r.points}', style: baloo(16, weight: 800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What earns points, in pictures.
class _Ways extends ConsumerWidget {
  const _Ways();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seen = ref.watch(
      gameProvider.select((m) => m.game?.islands.visited ?? const {}),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TileHeading('What earns points'),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (island, icon, name, points) in [
              (null, Icons.task_alt_rounded, 'Mission', 10),
              (null, Icons.assignment_rounded, 'Request', 8),
              (IslandId.sleepsea, Icons.scuba_diving_rounded, 'Dive', 8),
              (IslandId.sleepsea, Icons.sailing_rounded, 'Boat trip', 4),
              (IslandId.stargarden, Icons.local_florist_rounded, 'Harvest', 6),
              (IslandId.dunes, Icons.landscape_rounded, 'Caravan', 8),
            ])
              if (island == null || seen.contains(island))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: Palette.windowGlow),
                      const SizedBox(width: 6),
                      Flexible(child: Txt(name, style: baloo(14, weight: 700))),
                      const SizedBox(width: 6),
                      Txt(
                        '+$points',
                        style: baloo(14, weight: 800, color: Palette.moonGold),
                      ),
                    ],
                  ),
                ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
