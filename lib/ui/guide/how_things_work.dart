import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/dunes.dart';
import '../../config/islands.dart';
import '../../config/moon_tree.dart';
import '../../config/sleepsea.dart';
import '../../config/stargarden.dart';
import '../../config/stations.dart';

import '../../game/engine/dunes.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/stargarden.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';

/// One step of a small drawing: an icon with a word under it.
class DrawStep {
  const DrawStep(this.label, this.icon, this.color, {this.gameIcon});

  final String label;
  final IconData icon;
  final Color color;

  /// The game's own icon instead of [icon].
  final String? gameIcon;
}

/// One system, explained in one line and (where it has a flow) a drawing
/// of three to five icons (1.6). Rule: a feature isn't done until it has
/// its entry here.
class HowTo {
  const HowTo(
    this.id,
    this.title,
    this.line,
    this.icon, {
    this.draw = const [],
    required this.known,
  });

  final String id;
  final String title;
  final String line;
  final IconData icon;
  final List<DrawStep> draw;

  /// Whether the player has met it (nothing is spoiled before that).
  final bool Function(GameState g) known;

  /// Marks the entry as read.
  String get hint => 'guide_how_$id';
}

const _gold = Palette.moonGold;
const _blue = Color(0xFF8FD8FF);
const _violet = Color(0xFFC9A8FF);
const _green = Color(0xFF7FE0B0);
const _pink = Color(0xFFFFA8D2);

bool Function(GameState) _open(String unlock) =>
    (g) => UnlockRules.isOpen(g, unlock);
bool _always(GameState g) => true;
bool Function(GameState) _level(int level) =>
    (g) => g.growth.level >= level;

/// Every system of the game, in the order players meet them.
final List<HowTo> howThingsWork = [
  const HowTo(
    'flow',
    'Well, looms and Post',
    'Moonlight from the Well becomes dreams at the looms, and the Post '
        'delivers them for dreamlight. Follow the bouncing arrow: it is the best upgrade.',
    Icons.sync_alt_rounded,
    draw: [
      DrawStep('Moon Well', Icons.water_drop_rounded, _blue),
      DrawStep('Looms', Icons.cloud_rounded, _violet),
      DrawStep('Dream Post', Icons.mail_rounded, _pink),
      DrawStep(
        'Dreamlight',
        Icons.auto_awesome_rounded,
        _gold,
        gameIcon: 'cur_dreamlight',
      ),
    ],
    known: _always,
  ),
  const HowTo(
    'upgrades',
    'Upgrades and new looks',
    'Each upgrade makes a station faster. At levels 10, 25, 50, '
        '100, 200 and 300 the building gets a new look and makes twice as much.',
    Icons.arrow_circle_up_rounded,
    draw: [
      DrawStep('Lv 1', Icons.cottage_rounded, _violet),
      DrawStep('Lv 10', Icons.house_rounded, _blue),
      DrawStep('Lv 25', Icons.apartment_rounded, _gold),
    ],
    known: _always,
  ),
  HowTo(
    'keepers',
    'Helpers and carriers',
    'A helper runs a building for you, even while you are away. Tap '
        'their building and they hurry. Carriers walk dreams to the Post.',
    Icons.person_rounded,
    known: _open('loom_helper'),
  ),
  HowTo(
    'offline',
    'While you are away',
    'Playing always earns the most. While you are away, helpers go on more '
        'slowly and fill the night jar. It is full after 8 hours.',
    Icons.bedtime_rounded,
    draw: const [
      DrawStep('You leave', Icons.logout_rounded, _violet),
      DrawStep('The jar fills', Icons.hourglass_bottom_rounded, _blue),
      DrawStep('Collect', Icons.redeem_rounded, _gold),
    ],
    known: _open('loom_helper'),
  ),
  HowTo(
    'moments',
    'Map moments',
    'Tap surprises on the map before they fade: falling stars, sleepwalkers '
        'and lucid sparkles all pay.',
    Icons.touch_app_rounded,
    known: (g) => g.stats.momentsCaught > 0 || UnlockRules.isOpen(g, 'works'),
  ),
  HowTo(
    'works',
    'The Loomworks',
    'Machines polish, bottle and ribbon your dreams: each one raises what a '
        'dream is worth.',
    Icons.precision_manufacturing_rounded,
    draw: const [
      DrawStep('Polish', Icons.auto_fix_high_rounded, _violet),
      DrawStep('Bottle', Icons.liquor_rounded, _blue),
      DrawStep('Ribbon', Icons.card_giftcard_rounded, _pink),
    ],
    known: _open('works'),
  ),
  HowTo(
    'missions',
    'Missions',
    'New missions every day and every week pay gems, cards and shards. '
        'Finished ones also open the weekly chest.',
    Icons.checklist_rounded,
    known: _open('works'),
  ),
  HowTo(
    'lantern',
    'Lanterns',
    'Light a lantern to boost one station for a short while.',
    Icons.light_rounded,
    known: _open('lantern'),
  ),
  HowTo(
    'cards',
    'Helper cards',
    'Copies of a card level up its helper; at the top level, copies promote '
        'it to the next rarity.',
    Icons.style_rounded,
    draw: const [
      DrawStep('Copies', Icons.content_copy_rounded, _blue),
      DrawStep('Level', Icons.trending_up_rounded, _green),
      DrawStep('Rarity', Icons.workspace_premium_rounded, _gold),
    ],
    known: (g) => g.cards.isNotEmpty,
  ),
  HowTo(
    'rare_dreams',
    'Rare dreams',
    'Spinning looms sometimes find a rare dream; a full set of six gives a '
        'permanent perk.',
    Icons.collections_bookmark_rounded,
    draw: const [
      DrawStep('Spin', Icons.autorenew_rounded, _violet),
      DrawStep('Set of 6', Icons.grid_view_rounded, _blue),
      DrawStep('Perk', Icons.verified_rounded, _gold),
    ],
    known: (g) => g.collection.isNotEmpty,
  ),
  HowTo(
    'boulevard',
    'Sleepwalk Boulevard',
    'Sleepwalkers and parades stroll by here. Guide them home for a tip.',
    Icons.nightlife_rounded,
    known: _open('boulevard'),
  ),
  HowTo(
    'market',
    'Market prices',
    'Prices drift all day. Feature the kind of dream whose arrow points up.',
    Icons.storefront_rounded,
    draw: const [
      DrawStep('Price rises', Icons.trending_up_rounded, _green),
      DrawStep('Feature it', Icons.star_rounded, _gold),
      DrawStep('Sells for more', Icons.savings_rounded, _pink),
    ],
    known: _open('market'),
  ),
  HowTo(
    'board',
    'The Request Board',
    'A townsperson asks for certain dreams. Take your time: a request waits '
        'until it is done, and pays shards, gems and cards.',
    Icons.assignment_rounded,
    known: _open('board'),
  ),
  HowTo(
    'research',
    'Library research',
    'Research runs on a real clock, even while you are away. One study runs '
        'at a time.',
    Icons.menu_book_rounded,
    known: _open('library'),
  ),
  HowTo(
    'edge',
    'Nightmare Edge',
    'Chase nightmares off for essence and shards before they reach the town.',
    Icons.visibility_rounded,
    known: _open('edge'),
  ),
  HowTo(
    'minigames',
    'Minigames',
    'Plays refill over time. Your score picks a bronze, silver or gold '
        'reward.',
    Icons.sports_esports_rounded,
    draw: const [
      DrawStep('Play', Icons.play_arrow_rounded, _blue),
      DrawStep('Score', Icons.emoji_events_rounded, _gold),
      DrawStep('Plays refill', Icons.update_rounded, _green),
    ],
    known: (g) => g.minigames.isNotEmpty,
  ),
  HowTo(
    'companions',
    'Companions',
    'A tamed nightmare sleeps in the Nook and wakes as a companion. The '
        'active one gives its bonus.',
    Icons.pets_rounded,
    draw: const [
      DrawStep('Bottle one', Icons.science_rounded, _violet),
      DrawStep('Nook', Icons.hotel_rounded, _blue),
      DrawStep('Companion', Icons.pets_rounded, _pink),
    ],
    known: (g) => g.companions.nook.isNotEmpty || g.companions.hatched > 0,
  ),
  HowTo(
    'town_level',
    'Town Level',
    'Everything you buy fills the ring at the top. Each new Town Level opens '
        'buildings and brings shards and gems. Nothing is ever taken away.',
    Icons.trending_up_rounded,
    draw: const [
      DrawStep(
        'Buy',
        Icons.auto_awesome_rounded,
        _gold,
        gameIcon: 'cur_dreamlight',
      ),
      DrawStep('Level up', Icons.trending_up_rounded, _violet),
      DrawStep('New places', Icons.festival_rounded, _green),
    ],
    known: _level(2),
  ),
  HowTo(
    'builders',
    'Builders',
    'Each new building and each new look keeps one builder busy for a while. '
        'They work while you are away, too.',
    Icons.construction_rounded,
    draw: const [
      DrawStep('Pick a plot', Icons.place_rounded, _blue),
      DrawStep('They build', Icons.construction_rounded, _gold),
      DrawStep('It stands!', Icons.festival_rounded, _green),
    ],
    known: _level(2),
  ),
  HowTo(
    'moon_tree',
    'The Moon Tree',
    'Spend shards on the tree. Every node is a perk you keep for good.',
    Icons.account_tree_rounded,
    known: _level(MoonTree.unlockLevel),
  ),
  HowTo(
    'events',
    'Events',
    'A short event has its own little town. Each goal pays the moment you '
        'reach it.',
    Icons.celebration_rounded,
    known: _level(6),
  ),
  const HowTo(
    'islands',
    'Journeys and the world map',
    'The Dream Boat takes you to Driftlight Station. Each island has its own '
        'ride from there.',
    Icons.sailing_rounded,
    draw: [
      DrawStep('Town', Icons.location_city_rounded, _violet),
      DrawStep('Dream Boat', Icons.sailing_rounded, _blue),
      DrawStep('Station', Icons.fort_rounded, _gold),
      DrawStep('Islands', Icons.public_rounded, _green),
    ],
    known: IslandRules.buttonShows,
  ),
  const HowTo(
    'links',
    'How places help each other',
    'Every place sends something that helps the others. All of them earn at '
        'the same time.',
    Icons.hub_rounded,
    known: _beenAway,
  ),
  const HowTo(
    'landmarks',
    'The trade ring',
    'What one place makes lights up the landmark of the next. Tap the round '
        'picture on a landmark to light it.',
    Icons.cached_rounded,
    draw: [
      DrawStep('Dream town', Icons.location_city_rounded, _violet),
      DrawStep('Sleepsea', Icons.scuba_diving_rounded, _blue),
      DrawStep('Stargarden', Icons.star_rounded, _pink),
      DrawStep('Dunes', Icons.hourglass_bottom_rounded, _gold),
    ],
    known: _beenAway,
  ),
  HowTo(
    'dives',
    'Dives',
    'Tap the water to ping, tap a find to grab it, and surface before the '
        'air is gone. Deeper water hides rarer pearls.',
    Icons.scuba_diving_rounded,
    draw: const [
      DrawStep('Dive', Icons.scuba_diving_rounded, _blue),
      DrawStep(
        'Pearls',
        Icons.blur_circular_rounded,
        _pink,
        gameIcon: 'cur_pearl',
      ),
      DrawStep('Reef', Icons.spa_rounded, _green),
      DrawStep(
        'Deepglow',
        Icons.water_drop_rounded,
        _blue,
        gameIcon: 'cur_deepglow',
      ),
      DrawStep('Deeper', Icons.south_rounded, _violet),
    ],
    known: SeaRules.open,
  ),
  HowTo(
    'reef',
    'The reef',
    'Planted pearls glow day and night until the tide pools are full. A '
        'finer pearl takes the place of the plainest one.',
    Icons.spa_rounded,
    draw: const [
      DrawStep(
        'Plant',
        Icons.blur_circular_rounded,
        _pink,
        gameIcon: 'cur_pearl',
      ),
      DrawStep('Pools fill', Icons.hourglass_bottom_rounded, _blue),
      DrawStep(
        'Collect',
        Icons.water_drop_rounded,
        _green,
        gameIcon: 'cur_deepglow',
      ),
    ],
    known: SeaRules.open,
  ),
  HowTo(
    'inlays',
    'Pearls for the town',
    'Pearls sent home are set into the looms. Each inlay level lifts every '
        'loom for good.',
    Icons.home_rounded,
    draw: const [
      DrawStep(
        'Pearls',
        Icons.blur_circular_rounded,
        _pink,
        gameIcon: 'cur_pearl',
      ),
      DrawStep('Looms', Icons.cloud_rounded, _violet),
      DrawStep(
        'More light',
        Icons.auto_awesome_rounded,
        _gold,
        gameIcon: 'cur_dreamlight',
      ),
    ],
    known: SeaRules.open,
  ),
  HowTo(
    'divers',
    'Divers',
    'A diver goes down alone for 10 to 60 minutes and brings pearls back, '
        'also while the game is closed.',
    Icons.groups_rounded,
    known: (g) => SeaRules.of(g).level(SeaUpgrade.berths) > 0,
  ),
  HowTo(
    'stars_grow',
    'Growing stars',
    'Plant a seed, mist it once to save time, and tap the ripe star. The '
        'bed replants itself. Hold a bed to change it.',
    Icons.yard_rounded,
    draw: const [
      DrawStep('Seed', Icons.grain_rounded, _gold, gameIcon: 'cur_star_seeds'),
      DrawStep('Mist', Icons.water_drop_rounded, _blue),
      DrawStep('Ripe', Icons.star_rounded, _pink),
      DrawStep(
        'Stardust',
        Icons.auto_awesome_rounded,
        _pink,
        gameIcon: 'cur_stardust',
      ),
    ],
    known: GardenRules.open,
  ),
  HowTo(
    'crosses',
    'New kinds of star',
    'Put two harvested stars in the Pollinator. The right pair makes a '
        'star nobody has seen, and seeds to grow it.',
    Icons.local_florist_rounded,
    draw: const [
      DrawStep('A star', Icons.star_rounded, _blue),
      DrawStep('Another', Icons.star_rounded, _gold),
      DrawStep('Pollinator', Icons.local_florist_rounded, _violet),
      DrawStep('A new kind', Icons.auto_awesome_rounded, _pink),
    ],
    known: GardenRules.open,
  ),
  HowTo(
    'constellations',
    'Constellations',
    'Harvested stars go into the night sky. Every finished constellation '
        'lifts the town, the reef and the garden for good.',
    Icons.auto_awesome_rounded,
    draw: const [
      DrawStep('Harvest', Icons.star_rounded, _pink),
      DrawStep('Place', Icons.touch_app_rounded, _gold),
      DrawStep('It shines', Icons.auto_awesome_rounded, _gold),
      DrawStep('Every place', Icons.public_rounded, _green),
    ],
    known: GardenRules.open,
  ),
  HowTo(
    'gardeners',
    'Gardeners',
    'A gardener tends six plots: stars are picked and replanted, also while '
        'you are away, until the star barn is full.',
    Icons.person_rounded,
    known: (g) => GardenRules.of(g).level(GardenUpgrade.gardener) > 0,
  ),
  HowTo(
    'ondo',
    'Ondo’s runs',
    'Ondo flies for 1 to 8 hours and comes back with seeds of your newest '
        'kinds, starfruit, and sometimes a gardener’s card.',
    Icons.air_rounded,
    known: GardenRules.open,
  ),
  HowTo(
    'starfruit',
    'Starfruit',
    'Slow stars leave starfruit. Star looms make every dream in the town '
        'worth more, for good.',
    Icons.spa_rounded,
    draw: const [
      DrawStep('Slow stars', Icons.star_rounded, _violet),
      DrawStep(
        'Starfruit',
        Icons.spa_rounded,
        _gold,
        gameIcon: 'cur_starfruit',
      ),
      DrawStep('Star loom', Icons.cloud_rounded, _violet),
      DrawStep(
        'More light',
        Icons.auto_awesome_rounded,
        _gold,
        gameIcon: 'cur_dreamlight',
      ),
    ],
    known: GardenRules.open,
  ),
  HowTo(
    'caravans',
    'Caravans',
    'Tap one oasis, then another. The caravan loads up at both and sells at '
        'the market. Two different goods sell for 25% more.',
    Icons.route_rounded,
    draw: const [
      DrawStep('Oasis', Icons.water_rounded, _blue),
      DrawStep('Another', Icons.park_rounded, _green),
      DrawStep('Market', Icons.storefront_rounded, _violet),
      DrawStep(
        'Glimmer sand',
        Icons.landscape_rounded,
        _gold,
        gameIcon: 'cur_glimmer',
      ),
    ],
    known: DunesRules.open,
  ),
  HowTo(
    'prices',
    'The Sandglass Market',
    'Prices change every 4 hours. The good everybody wants pays double. '
        'Contracts ask for a few loads of one good.',
    Icons.storefront_rounded,
    known: DunesRules.open,
  ),
  HowTo(
    'hourglass',
    'The Great Hourglass',
    'It fills while you play anywhere. Turn it over, and all the saved '
        'minutes pass at once in the place you pick.',
    Icons.hourglass_bottom_rounded,
    draw: const [
      DrawStep('Play', Icons.touch_app_rounded, _pink),
      DrawStep(
        'It fills',
        Icons.hourglass_bottom_rounded,
        _gold,
        gameIcon: 'cur_time',
      ),
      DrawStep('Turn it', Icons.flip_camera_android_rounded, _violet),
      DrawStep('A place jumps ahead', Icons.public_rounded, _green),
    ],
    known: DunesRules.open,
  ),
  HowTo(
    'sleep_sand',
    'Sleep sand',
    'Sleep sand is not sold. Send it out: more sleepers for the town, a '
        'brighter reef, or faster stars. It lasts for good.',
    Icons.bedtime_rounded,
    draw: const [
      DrawStep(
        'Sleep sand',
        Icons.bedtime_rounded,
        _violet,
        gameIcon: 'cur_sleep_sand',
      ),
      DrawStep('Send it', Icons.send_rounded, _blue),
      DrawStep('Another place', Icons.public_rounded, _green),
      DrawStep('More, for good', Icons.auto_awesome_rounded, _gold),
    ],
    known: DunesRules.open,
  ),
  HowTo(
    'storms',
    'Sandstorms',
    'A storm makes caravans take a detour. When it has passed, tap what '
        'glints: sometimes a buried oasis comes to light.',
    Icons.cyclone_rounded,
    known: DunesRules.open,
  ),
  HowTo(
    'masters',
    'Caravan masters',
    'A master runs a caravan’s route again and again, also while you are '
        'away, until the yard is full.',
    Icons.person_rounded,
    known: (g) => DunesRules.of(g).level(DuneUpgrade.masters) > 0,
  ),
  HowTo(
    'sandman',
    'The search for the Sandman',
    'Five oases and Grain’s letters each hold a clue. With all of them and '
        'enough saved time, you can wake him.',
    Icons.search_rounded,
    draw: const [
      DrawStep('Clues', Icons.search_rounded, _blue),
      DrawStep(
        'Saved time',
        Icons.hourglass_bottom_rounded,
        _gold,
        gameIcon: 'cur_time',
      ),
      DrawStep('He wakes', Icons.wb_twilight_rounded, _pink),
    ],
    known: DunesRules.open,
  ),
];

bool _beenAway(GameState g) => g.islands.visited.isNotEmpty;

HowTo howTo(String id) => howThingsWork.firstWhere((h) => h.id == id);

/// The entry a station's "?" opens.
String howToOfStation(StationId id) => switch (id) {
  StationId.well || StationId.looms || StationId.post => 'flow',
  StationId.works => 'works',
  StationId.lantern => 'lantern',
  StationId.boulevard => 'boulevard',
  StationId.market => 'market',
  StationId.library => 'research',
  StationId.edge => 'edge',
  StationId.gate => 'town_level',
};

/// Three to five icons with arrows between them; wraps on small phones.
class FlowDrawing extends StatelessWidget {
  const FlowDrawing(this.steps, {super.key});

  final List<DrawStep> steps;

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: [for (final s in steps) tr(s.label)].join(' → '),
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: Palette.locked,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          runSpacing: 8,
          children: [
            for (final (i, s) in steps.indexed)
              // The arrow stays with the step it points at.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.only(right: 2),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: Palette.textDim,
                      ),
                    ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      maxWidth: 120,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        s.gameIcon != null
                            ? GameIcon(s.gameIcon!, size: 26)
                            : Icon(s.icon, size: 26, color: s.color),
                        Txt(
                          // Four in a row fit a phone when two-word names
                          // take two lines.
                          steps.length > 3
                              ? tr(s.label).replaceFirst(' ', '\n')
                              : s.label,
                          textAlign: TextAlign.center,
                          style: baloo(14, weight: 600, height: 1.15),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The "?" on a card or sheet: its line and drawing again.
class HowToButton extends StatelessWidget {
  const HowToButton(this.id, {super.key});

  final String id;

  static Future<void> open(BuildContext context, String id) {
    final h = howTo(id);
    return showGameDialog<void>(
      context,
      (_) => GameDialog(
        key: Key('how-$id'),
        title: h.title,
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Txt(h.line, style: baloo(15)),
              if (h.draw.isNotEmpty) ...[
                const SizedBox(height: 12),
                FlowDrawing(h.draw),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IconButton(
    key: Key('how-to-$id'),
    tooltip: tr('How this works'),
    onPressed: () => open(context, id),
    icon: const Icon(Icons.help_outline_rounded, color: Palette.textDim),
  );
}

/// Whether [id] may be named: before its first teaser it is only a "?".
bool islandNamed(GameState g, IslandId id, DateTime now) =>
    IslandRules.stage(g, id, now) != IslandStage.hidden;
