import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/number_format.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/collections.dart';
import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';
import 'dialogs.dart';
import '../widgets/content_widgets.dart';
import 'achievements_sheet.dart';
import 'cards_sheet.dart';
import 'collections_sheet.dart';
import 'missions_sheet.dart';
import 'moon_tree_screen.dart';
import '../../ui/widgets/txt.dart';

/// The Journal: one place for missions, achievements, rare dreams, the
/// card album and the Moon Tree, each with a badge when a reward waits.
class JournalSheet extends ConsumerWidget {
  const JournalSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet(context, (_) => const JournalSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final preview = ref.watch(gameProvider.select((m) => m.eventPreview));
    final c = ref.read(gameProvider.notifier);
    final claim = Claimables.of(g);
    final chest = Engine.chestStatus(g, c.now);
    final treeOpen = SkillRules.treeOpen(g);
    final daily = g.missions.daily;
    final carded = Towns.allLooms
        .where((l) => HelperCards.of(g, l.id).level > 0)
        .length;

    void sheet(String section, Widget Function() build) {
      c.logJournal(section);
      showGameSheet(context, (_) => build());
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Journal'),
        Flexible(
          child: ListView(
            key: const Key('journal-list'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8),
            children: [
              _JournalTile(
                key: const Key('journal-chest'),
                icon: Icons.calendar_month_rounded,
                color: Palette.moonGold,
                title: 'Daily chest',
                subtitle: chest.available
                    ? tr('{0} stars waiting', [chest.stars])
                    : tr('Day {0} claimed. More tomorrow', [chest.day]),
                badge: chest.available ? 1 : 0,
                onTap: () {
                  c.logJournal('chest');
                  ChestDialog.open(context, c.now);
                },
              ),
              _JournalTile(
                key: const Key('journal-missions'),
                icon: Icons.flag_rounded,
                color: Palette.aurora[0],
                title: 'Missions',
                subtitle: tr('{0} of {1} daily done', [
                  daily.where((m) => m.claimed).length,
                  daily.length,
                ]),
                badge: claim.missions,
                onTap: () => sheet('missions', () => const MissionsSheet()),
              ),
              _JournalTile(
                key: const Key('journal-achievements'),
                icon: Icons.emoji_events_rounded,
                color: Palette.moonGold,
                title: 'Achievements',
                subtitle: tr('{0} of {1} done', [
                  g.claimedAchievements.length,
                  Balance.achievements.length,
                ]),
                badge: claim.achievements,
                onTap: () =>
                    sheet('achievements', () => const AchievementsSheet()),
              ),
              _JournalTile(
                key: const Key('journal-collections'),
                icon: Icons.bubble_chart_rounded,
                color: Palette.aurora[2],
                title: 'Rare dreams',
                subtitle: tr('{0} of {1} found', [
                  RareDreams.found(g),
                  Collections.allDreams.length,
                ]),
                onTap: () =>
                    sheet('collections', () => const CollectionsSheet()),
              ),
              _JournalTile(
                key: const Key('journal-cards'),
                icon: Icons.style_rounded,
                color: const Color(0xFFFF9FC8),
                title: 'Card album',
                subtitle: tr('{0} of {1} helpers carded', [
                  carded,
                  Towns.allLooms.length,
                ]),
                badge: claim.cardsReady,
                onTap: () => sheet('cards', () => const CardsSheet()),
              ),
              _JournalTile(
                key: const Key('journal-tree'),
                icon: Icons.park_rounded,
                color: Palette.aurora[1],
                title: 'Moon Tree',
                subtitle: treeOpen
                    ? tr('{0} of {1} grown · {2} shards', [
                        g.skills.length,
                        MoonTree.nodes.length,
                        formatCount(g.shards),
                      ])
                    : 'Opens after your first Dawn',
                dot: claim.skillReady,
                onTap: () {
                  c.logJournal('tree');
                  MoonTreeScreen.open(context);
                },
              ),
              if (kDebugMode) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('event-preview'),
                  contentPadding: EdgeInsets.zero,
                  title: Txt(
                    'Preview festival (debug)',
                    style: baloo(14, weight: 700),
                  ),
                  subtitle: Txt(
                    'Runs the next event now on a throwaway copy.',
                    style: baloo(14, color: Palette.textDim),
                  ),
                  value: preview,
                  onChanged: c.setEventPreview,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _JournalTile extends StatelessWidget {
  const _JournalTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
    this.dot = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;
  final bool dot;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: GlowCard(
          glow: badge > 0 || dot ? color : null,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.2),
                  border: Border.all(color: color, width: 2),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(title, style: baloo(16, weight: 800)),
                    Txt(subtitle, style: baloo(14, color: Palette.textDim)),
                  ],
                ),
              ),
              CountBadge(
                count: dot ? null : badge,
                show: dot || badge > 0,
                child: const SizedBox(width: 20, height: 20),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Palette.textDim),
            ],
          ),
        ),
      ),
    ),
  );
}
