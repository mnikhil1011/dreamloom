import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/diary.dart';
import '../../config/collections.dart';
import '../../config/moon_tree.dart';
import '../../config/night_pass.dart';
import '../../config/towns.dart';
import '../../game/engine/saga.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/launch.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import 'dialogs.dart';
import '../widgets/content_widgets.dart';
import '../widgets/tiles.dart';
import 'achievements_sheet.dart';
import 'cards_sheet.dart';
import 'collections_sheet.dart';
import 'diary_sheet.dart';
import '../../config/social.dart';
import '../social/social_sheet.dart';
import 'friends_sheet.dart';
import 'missions_sheet.dart';
import 'night_pass_sheet.dart';
import '../../config/surveys.dart';
import '../home/calm.dart';
import '../survey/survey_sheet.dart';
import '../../config/moon.dart';
import '../../config/homecoming.dart';
import '../bedtime/bedtime_sheet.dart';
import '../homecoming/homecoming_ui.dart';
import '../nights/night_sheet.dart';
import 'event_screen.dart';
import 'whats_next_sheet.dart';
import 'moon_tree_screen.dart';
import '../../ui/widgets/txt.dart';

/// The Journal: one place for missions, achievements, rare dreams, the
/// card album and the Moon Tree, each with a badge when a reward waits.
class JournalSheet extends ConsumerWidget {
  const JournalSheet({super.key});

  /// Its tiles' pictures, loaded before it opens (home_screen.dart).
  static const List<(String, double)> pics = [
    ('menu_chest', _picture),
    ('menu_missions', _picture),
    ('menu_pass', _picture),
    ('menu_next', _picture),
    ('menu_trophy', _picture),
    ('menu_rare', _picture),
    ('menu_cards', _picture),
    ('menu_tree', _picture),
    ('menu_friends', _picture),
    ('menu_letter', _picture),
  ];
  static const double _picture = 80;

  static Future<void> open(BuildContext context) =>
      showGameSheet(context, (_) => const JournalSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final preview = ref.watch(gameProvider.select((m) => m.eventPreview));
    final c = ref.read(gameProvider.notifier);
    final claim = Claimables.of(g);
    final friends =
        Social.on &&
        ref.watch(socialDotsProvider.select((d) => d.friends > 0 || d.clan));
    final chest = Engine.chestStatus(g, c.now);
    final event = Engine.activeEvent(c.eventNow, g);
    final survey = SurveyRules.due(g, c.now);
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
              TileGrid(
                tile: 140,
                children: [
                  _JournalTile(
                    key: const Key('journal-chest'),
                    picture: 'menu_chest',
                    color: Palette.moonGold,
                    title: 'Daily chest',
                    line: chest.available
                        ? tr('{0} waiting', [gemWords(chest.stars)])
                        : 'More tomorrow',
                    badge: chest.available ? 1 : 0,
                    onTap: () {
                      c.logJournal('chest');
                      ChestDialog.open(context, c.now);
                    },
                  ),
                  _JournalTile(
                    key: const Key('journal-missions'),
                    picture: 'menu_missions',
                    color: Palette.aurora[0],
                    title: 'Missions',
                    done: daily.where((m) => m.claimed).length,
                    of: daily.length,
                    badge: claim.missions,
                    onTap: () => sheet('missions', () => const MissionsSheet()),
                  ),
                  if (PassRules.running(g))
                    _JournalTile(
                      key: const Key('journal-pass'),
                      picture: 'menu_pass',
                      color: Palette.lilac,
                      title: 'Night Pass',
                      done: PassRules.reached(g.launch.pass),
                      of: NightPass.steps,
                      badge: claim.pass,
                      onTap: () => sheet('pass', () => const NightPassSheet()),
                    ),
                  if (event != null)
                    _JournalTile(
                      key: const Key('journal-event'),
                      icon: event.icon,
                      color: Color(event.color),
                      title: event.name,
                      line: 'On now',
                      dot: false,
                      onTap: () {
                        c.logJournal('event');
                        unawaited(EventScreen.open(context));
                      },
                    ),
                  if (g.homecoming.under)
                    _JournalTile(
                      key: const Key('journal-home'),
                      picture: 'moments/moment_falling_star',
                      color: Palette.moonGold,
                      title: 'Welcome home',
                      line: tr('Day {0} of {1}', [
                        g.homecoming.taken + 1,
                        Homecoming.length,
                      ]),
                      badge: HomecomingRules.ready(g) ? 1 : 0,
                      onTap: () => sheet('home', () => const HomecomingSheet()),
                    ),
                  if (BedtimeRules.open(g))
                    _JournalTile(
                      key: const Key('journal-bedtime'),
                      picture: 'menu_letter',
                      color: Palette.lilac,
                      title: 'Bedtime dream',
                      line: BedtimeRules.ready(g, c.now)
                          ? 'Open last night’s dream'
                          : BedtimeRules.tucked(g, c.now)
                          ? 'Opens in the morning'
                          : 'Pick one for tonight',
                      badge: BedtimeRules.ready(g, c.now) ? 1 : 0,
                      dot: BedtimeRules.canPick(g, c.now),
                      onTap: () => sheet('bedtime', () => const BedtimeSheet()),
                    ),
                  if (NightRules.open(g, c.now))
                    _JournalTile(
                      key: const Key('journal-sky'),
                      picture: 'moments/moment_falling_star',
                      color: Palette.sky,
                      title: 'The night sky',
                      line:
                          NightRules.running(g, c.now)?.def.name ??
                          Moon.name(Moon.phase(c.now)),
                      onTap: () => sheet('sky', () => const NightSheet()),
                    ),
                  if (survey != null)
                    _JournalTile(
                      key: const Key('journal-survey'),
                      picture: 'luma/luma_happy',
                      color: Palette.aurora[1],
                      title: 'Five quick taps',
                      line: tr('+{0} gems', [Surveys.stars]),
                      onTap: () => SurveySheet.open(context, survey),
                    ),
                  _JournalTile(
                    key: const Key('journal-next'),
                    picture: 'menu_next',
                    color: Palette.sky,
                    title: 'What’s next',
                    line: 'Places, looks and events',
                    onTap: () => sheet('next', () => const WhatsNextSheet()),
                  ),
                  _JournalTile(
                    key: const Key('journal-achievements'),
                    picture: 'menu_trophy',
                    color: Palette.peach,
                    title: 'Achievements',
                    done: g.claimedAchievements.length,
                    of: AchievementRules.shownCount(g),
                    badge: claim.achievements,
                    onTap: () =>
                        sheet('achievements', () => const AchievementsSheet()),
                  ),
                  _JournalTile(
                    key: const Key('journal-collections'),
                    picture: 'menu_rare',
                    color: Palette.aurora[2],
                    title: 'Rare dreams',
                    done: RareDreams.found(g),
                    of: Collections.allDreams.length,
                    onTap: () =>
                        sheet('collections', () => const CollectionsSheet()),
                  ),
                  if (DiaryRules.pages(g) > 0 || SagaRules.heard(g) > 0)
                    _JournalTile(
                      key: const Key('journal-diary'),
                      picture: 'menu_book',
                      color: Palette.rose,
                      title: 'Dream Diary',
                      done: DiaryRules.pages(g),
                      of: Diary.pages.length,
                      onTap: () => sheet('diary', () => const DiarySheet()),
                    ),
                  if (Calm.cards(g, c.now))
                    _JournalTile(
                      key: const Key('journal-cards'),
                      picture: 'menu_cards',
                      color: Palette.lilac,
                      title: 'Card album',
                      done: carded,
                      of: Towns.allLooms.length,
                      badge: claim.cardsReady,
                      onTap: () => sheet('cards', () => const CardsSheet()),
                    ),
                  _JournalTile(
                    key: const Key('journal-tree'),
                    picture: 'menu_tree',
                    color: Palette.mint,
                    title: 'Moon Tree',
                    locked: !treeOpen,
                    line: treeOpen
                        ? null
                        : tr('Town Level {0}', [MoonTree.unlockLevel]),
                    done: g.skills.length,
                    of: MoonTree.nodes.length,
                    dot: claim.skillReady,
                    onTap: () {
                      c.logJournal('tree');
                      MoonTreeScreen.open(context);
                    },
                  ),
                  _JournalTile(
                    key: const Key('journal-friends'),
                    picture: 'menu_friends',
                    color: Palette.sky,
                    title: 'Friends',
                    line: 'Invite and earn',
                    dot: friends,
                    onTap: () {
                      c.logInviteScreen();
                      showGameSheet<void>(
                        context,
                        (_) => Social.on
                            ? const SocialSheet()
                            : const FriendsSheet(),
                      );
                    },
                  ),
                ],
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

/// One place of the journal: its picture, and how far it has come.
class _JournalTile extends StatelessWidget {
  const _JournalTile({
    super.key,
    this.picture = '',
    this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.line,
    this.done = 0,
    this.of = 0,
    this.badge = 0,
    this.dot = false,
    this.locked = false,
  });

  final String picture;

  /// A drawn icon in place of [picture]: the festivals have those.
  final String? icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  /// Words in place of the bar.
  final String? line;
  final int done;
  final int of;
  final int badge;
  final bool dot;
  final bool locked;

  @override
  Widget build(BuildContext context) => PicTile(
    onTap: onTap,
    accent: color,
    lit: badge > 0 || dot,
    picture: icon != null
        ? GameIcon(icon!, size: JournalSheet._picture)
        : IslandPic(picture, height: JournalSheet._picture, silhouette: locked),
    name: title,
    line: line,
    corner: Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 22, 8),
      child: CountBadge(
        count: dot ? null : badge,
        show: dot || badge > 0,
        child: const SizedBox.square(dimension: 14),
      ),
    ),
    extra: [
      if (line == null) ...[
        const SizedBox(height: 4),
        SoftBar(value: of == 0 ? 0 : done / of, color: color, height: 7),
        const SizedBox(height: 2),
        Txt(
          tr('{0} of {1}', [done, of]),
          textAlign: TextAlign.center,
          style: baloo(14, weight: 700, color: Palette.textDim),
        ),
      ],
    ],
  );
}
