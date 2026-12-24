import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/stargarden.dart';
import '../../game/engine/engine.dart' show StationRules, UnlockRules;
import '../../game/model/game_state.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import 'station_pictures.dart';
import 'station_cards.dart' show StationRef, mapRequestProvider, stationName;
import '../../ui/widgets/txt.dart';

/// Everything the town counts, explained (1.4: "the currency and what
/// does what is not explained properly").
enum Resource {
  moonlight(
    'Moonlight',
    Icons.water_drop_rounded,
    Color(0xFF8FD8FF),
    what: 'Light drawn up from the Moon Well, kept in its bucket.',
    how: 'Tap the Moon Well (or hire a Well-keeper).',
    use: 'The looms spin it into dreams. No moonlight, no spinning.',
    luma:
        'That glow in the bucket is moonlight! The looms need it to spin '
        'dreams.',
  ),
  dreams(
    'Dreams',
    Icons.cloud_rounded,
    Color(0xFFC9A8FF),
    what: 'Dreams spun by the looms, waiting on the porches.',
    how: 'Tap a loom: it takes moonlight and spins dreams.',
    use: 'The Dream Post delivers them to sleepers, for dreamlight.',
    luma:
        'You spun a dream! It waits on the porch until the Dream Post '
        'delivers it.',
  ),
  dreamlight(
    'Dreamlight',
    Icons.auto_awesome_rounded,
    Palette.moonGold,
    icon: 'cur_dreamlight',
    what: 'The town\'s money: the glow of a delivered dream.',
    how: 'The Dream Post delivers dreams. Each one pays dreamlight.',
    use: 'Levels, new looms, keepers, machines: almost everything.',
    luma:
        'Dreamlight! That is what deliveries pay. Spend it on upgrades and '
        'helpers.',
  ),
  stars(
    'Stars',
    Icons.star_rounded,
    Color(0xFFFFE27A),
    icon: 'cur_star',
    what: 'Rare little stars, kept across Dawns.',
    how: 'Achievements, wishes, requests, the daily chest.',
    use: 'Boosts, helper cards and treats in the shop.',
    luma: 'A star! Keep them: the shop trades them for boosts and cards.',
  ),
  shards(
    'Moon shards',
    Icons.diamond_rounded,
    Color(0xFF9FE3FF),
    icon: 'cur_shard',
    what: 'Splinters of moon, shared by every place you visit.',
    how: 'Every Dawn, missions, achievements, requests and Nightmare Edge.',
    use: 'Perks on the Moon Tree. You keep every perk for good.',
    luma: 'Moon shards! The Moon Tree turns them into perks you keep.',
  ),
  moonstones(
    'Moonstones',
    Icons.brightness_3_rounded,
    Color(0xFFE6DCFF),
    icon: 'cur_moonstone',
    what: 'What a night earns at Dawn. They stay forever.',
    how: 'Greet Dawn at the Moon Gate: the more you earned, the more.',
    use: 'Each one makes every dream worth 10% more, every night after.',
    luma:
        'Moonstones! Each one makes every dream worth more, forever. That is '
        'why Dawn is worth it.',
  ),
  essence(
    'Nightmare essence',
    Icons.blur_on_rounded,
    Color(0xFFB98CFF),
    what: 'What is left of a nightmare once it is shooed away.',
    how: 'The Nightmare Edge and its minigames, and the weekly chest.',
    use: 'Feeds the companions in the Nook.',
    luma: 'Nightmare essence! The companions in the Nook love it.',
  ),
  deepglow(
    'Deepglow',
    Icons.water_drop_rounded,
    Color(0xFF3FD8CC),
    icon: 'cur_deepglow',
    place: IslandId.sleepsea,
    what: 'The Sleepsea\'s money: light gathered from the reef.',
    how: 'Pearls planted on the reef glow all day, even while you are away.',
    use: 'The Bell, the reef, divers and the workshop. Never the town.',
    luma: 'Deepglow! The reef makes it, and the Bell needs it to go deeper.',
  ),
  pearls(
    'Pearls',
    Icons.blur_circular_rounded,
    Color(0xFFFFC8DC),
    icon: 'cur_pearl',
    place: IslandId.sleepsea,
    what: 'Forgotten dreams, grown round and bright on the sea floor.',
    how: 'Bring them up on dives, or let your divers find them.',
    use: 'Plant them for deepglow, or send them home to lift every loom.',
    luma: 'A pearl! Plant it on the reef, or send it home to the looms.',
  ),
  stardust(
    'Stardust',
    Icons.auto_awesome_rounded,
    Color(0xFFF2A7D8),
    icon: 'cur_stardust',
    place: IslandId.stargarden,
    what: 'The Stargarden\'s money: glitter from ripe stars.',
    how: 'Every star you harvest, and every moth you shoo.',
    use: 'Greenhouses, plots, soil and gardeners. Never the town.',
    luma: 'Stardust! Ripe stars are full of it.',
  ),
  starfruit(
    'Starfruit',
    Icons.spa_rounded,
    Color(0xFFFF9A5A),
    icon: 'cur_starfruit',
    place: IslandId.stargarden,
    what: 'A sweet fruit that slow stars leave behind.',
    how: 'Harvest stars that take 30 minutes or more, or send Ondo out.',
    use: 'Star looms for the town, the Bell\'s starlight, keepers, research.',
    luma: 'Starfruit! Ondo trades it for things that help everywhere.',
  ),
  starSeeds(
    'Star seeds',
    Icons.grain_rounded,
    Color(0xFFD9A066),
    icon: 'cur_star_seeds',
    place: IslandId.stargarden,
    what: 'One seed grows one kind of star, again and again.',
    how: 'Cross two stars, catch falling ones, or send Ondo out.',
    use: 'Plant them. A bed replants itself until you change it.',
    luma: 'A new seed! Give it a bed in the garden.',
  ),
  glimmer(
    'Glimmer sand',
    Icons.landscape_rounded,
    Color(0xFFF2C35A),
    icon: 'cur_glimmer',
    place: IslandId.dunes,
    what: 'The Dunes\' money: sand that has seen the sun rise.',
    how: 'Caravans carry goods from two oases and sell them at the market.',
    use: 'New oases, caravans, masters and saddlebags. Never the town.',
    luma: 'Glimmer sand! The market pays with it.',
  ),
  sleepSand(
    'Sleep sand',
    Icons.bedtime_rounded,
    Color(0xFFB7A2F0),
    icon: 'cur_sleep_sand',
    place: IslandId.dunes,
    what: 'The Sandman\'s own sand. One pinch, and everybody yawns.',
    how: 'Some oases make it. Their caravans bring it home.',
    use: 'More sleepers for the town, a brighter reef, faster stars.',
    luma: 'Sleep sand! It helps every other place, for good.',
  ),
  bankedTime(
    'Saved time',
    Icons.hourglass_bottom_rounded,
    Color(0xFF9FE0FF),
    icon: 'cur_time',
    place: IslandId.dunes,
    what: 'Minutes that run into the Great Hourglass.',
    how: 'It fills while you play anywhere, and a little while you are away.',
    use: 'Turn the glass: the saved minutes pass at once in one place.',
    luma: 'The Great Hourglass has saved some time for you. Turn it!',
  );

  const Resource(
    this.title,
    this.iconData,
    this.color, {
    this.icon,
    this.place,
    required this.what,
    required this.how,
    required this.use,
    required this.luma,
  });

  final String title;
  final IconData iconData;
  final Color color;

  /// The island it belongs to; null for the town's and the shared ones.
  final IslandId? place;

  /// The town's page: its own, and what every place shares.
  static final List<Resource> town = [
    for (final r in values)
      if (r.place == null) r,
  ];

  static List<Resource> of(IslandId id) => [
    for (final r in values)
      if (r.place == id) r,
  ];

  /// The game's own icon for it, if it has one.
  final String? icon;
  final String what;
  final String how;
  final String use;

  /// What Luma says the first time it is earned.
  final String luma;

  /// The hint id that marks Luma's first line as heard.
  String get hint => 'res_$name';

  /// The hint ids of the guide's dot (until its card is opened) and of the
  /// "i" button's glow when it first appears (1.6).
  String get guideHint => 'guide_res_$name';
  String get glowHint => 'guide_glow_$name';

  /// Whether Dawn takes it.
  bool get resetsAtDawn => switch (this) {
    moonlight || dreams || dreamlight => true,
    _ => false,
  };

  /// Shared by every place.
  bool get shared => this == stars || this == shards;

  /// The station that makes it, for "Show me".
  StationRef? source(GameState g) {
    final r = switch (this) {
      moonlight => const StationRef(StationId.well),
      dreams => const StationRef(StationId.looms),
      dreamlight => const StationRef(StationId.post),
      shards || moonstones => const StationRef(StationId.gate),
      essence => const StationRef(StationId.edge),
      stars => const StationRef(StationId.market),
      // Not in the town: the island itself shows it.
      deepglow ||
      pearls ||
      stardust ||
      starfruit ||
      starSeeds ||
      glimmer ||
      sleepSand ||
      bankedTime => null,
    };
    if (r == null) return null;
    if (this == stars && !UnlockRules.isOpen(g, 'board')) return null;
    return StationRules.isOpen(g, r.station) ? r : null;
  }

  /// How much the player has now (0 where it is not kept as a count).
  double amount(GameState g) => switch (this) {
    moonlight => g.well.stock,
    dreams => g.porch,
    dreamlight => g.dreamlight,
    stars => g.stars.toDouble(),
    shards => g.shards.toDouble(),
    moonstones => g.moonstones.toDouble(),
    essence => g.companions.essence,
    deepglow => SeaRules.of(g).deepglow,
    pearls => SeaRules.of(g).bagCount.toDouble(),
    stardust => GardenRules.of(g).dust,
    starfruit => GardenRules.of(g).fruit.toDouble(),
    starSeeds => GardenRules.of(
      g,
    ).seeds.values.fold(0, (a, b) => a + b).toDouble(),
    glimmer => DunesRules.of(g).sand,
    sleepSand => DunesRules.of(g).sleep.toDouble(),
    bankedTime => DunesRules.of(g).bank.floorToDouble(),
  };

  /// Whether it has ever been earned (for Luma's first line).
  bool earned(GameState g) => switch (this) {
    moonlight => g.stats.wellDraws > 0 || g.well.stock > 0,
    dreams => g.stats.woven > 0,
    dreamlight => g.totalEarned > 0,
    stars => g.stars > 0,
    shards => g.shards > 0 || g.stats.shardsEarned > 0,
    moonstones => g.moonstones > 0,
    essence => g.companions.essence > 0,
    deepglow => SeaRules.of(g).lifetimeGlow > 0,
    pearls => SeaRules.of(g).dives > 0,
    stardust => GardenRules.of(g).lifetimeDust > 0,
    starfruit => GardenRules.of(g).fruit > 0 || GardenRules.of(g).starLooms > 0,
    starSeeds => GardenRules.of(g).startedMs > 0,
    glimmer => DunesRules.of(g).lifetimeSand > 0,
    sleepSand => DunesRules.of(g).lifetimeSleep > 0,
    bankedTime => DunesRules.of(g).startedMs > 0,
  };

  Widget iconWidget({double size = 22}) => icon != null
      ? GameIcon(icon!, size: size)
      : Icon(iconData, size: size, color: color);
}

/// The first resource earned that Luma has not explained yet.
Resource? resourceToExplain(GameState g) {
  for (final r in Resource.town) {
    // The first three are the tutorial itself, seen with one's own eyes.
    if (r == Resource.moonlight ||
        r == Resource.dreams ||
        r == Resource.dreamlight) {
      continue;
    }
    if (r.earned(g) && !g.hintsSeen.contains(r.hint)) return r;
  }
  return null;
}

/// "What is this? How do I get it? What is it for?" for one resource.
class ResourceSheet extends ConsumerWidget {
  const ResourceSheet({super.key, required this.resource});

  final Resource resource;

  static Future<void> open(BuildContext context, Resource r) =>
      showGameSheet<void>(context, (_) => ResourceSheet(resource: r));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = resource;
    // Each town has its own name for the post (Tide Dock, Wind Lift).
    final post = ref.watch(
      gameProvider.select(
        (m) => stationName(m.game!, const StationRef(StationId.post)),
      ),
    );
    final source = ref.watch(gameProvider.select((m) => r.source(m.game!)));
    final amount = ref.watch(gameProvider.select((m) => r.amount(m.game!)));
    String named(String text) => text.replaceAll('Dream Post', post);
    Widget row(String q, String a) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Txt(q, style: baloo(14, weight: 800, color: r.color)),
          Txt(named(a), style: baloo(15)),
        ],
      ),
    );
    return Column(
      key: Key('resource-${r.name}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(r.title, picture: r.iconWidget(size: 56)),
        // Large text on a small phone: it scrolls.
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Txt(named(r.what), style: baloo(15, weight: 600)),
                const SizedBox(height: 6),
                Txt(
                  tr('You have {0}', [formatNumber(amount)]),
                  key: const Key('resource-amount'),
                  style: baloo(
                    15,
                    weight: 700,
                    color: Palette.moonGold,
                  ).tabular,
                ),
                const SizedBox(height: 10),
                row('How do I get it?', r.how),
                row('What is it for?', r.use),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Fact(
                      good: !r.resetsAtDawn,
                      icon: Icons.wb_twilight_rounded,
                      text: r.resetsAtDawn
                          ? 'Starts again at Dawn'
                          : 'Yours after Dawn',
                    ),
                    _Fact(
                      good: r.shared,
                      icon: Icons.sailing_rounded,
                      text: r.shared
                          ? 'Every place shares it'
                          : r.place == null
                          ? 'Only in the dream town'
                          : tr('Only in {0}', [Islands.of(r.place!).name]),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (source != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PopButton(
                      key: const Key('resource-show-me'),
                      onPressed: () =>
                          ref.read(mapRequestProvider.notifier).show(source),
                      child: const Txt('Show me'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One short fact on a currency: an icon, a few words.
class _Fact extends StatelessWidget {
  const _Fact({required this.good, required this.icon, required this.text});

  final bool good;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = good ? Palette.aurora[0] : const Color(0xFFFFB454);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 6),
          Flexible(child: Txt(text, style: baloo(14, weight: 700))),
        ],
      ),
    );
  }
}

/// The town's flow, folded into the top bar (1.5): moonlight → dreams →
/// dreamlight as three small icons, the first two with how much there is
/// (dreamlight's number is right above). A tap opens [FlowExplainer].
class FlowStrip extends ConsumerWidget {
  const FlowStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    Widget part(Resource r, [double? amount]) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The same picture as everywhere else (the counter right above).
        r.iconWidget(size: 17),
        if (amount != null) ...[
          const SizedBox(width: 3),
          Txt(
            formatNumber(amount),
            style: baloo(14, weight: 700, height: 1.1).tabular,
          ),
        ],
      ],
    );
    const arrow = Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 13,
        color: Palette.textDim,
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        button: true,
        label: tr(
          '{0} moonlight becomes dreams, {1} dreams become dreamlight. Tap to learn more',
          [formatNumber(g.well.stock), formatNumber(g.porch)],
        ),
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('flow-strip'),
          behavior: HitTestBehavior.opaque,
          onTap: () => FlowExplainer.open(context),
          // A slim pill in a 48 dp tap target.
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.topLeft,
            width: 210,
            padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xD917143E),
                borderRadius: BorderRadius.circular(14),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    part(Resource.moonlight, g.well.stock),
                    arrow,
                    part(Resource.dreams, g.porch),
                    arrow,
                    part(Resource.dreamlight),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One screen on how the town works, from a tap on the flow strip.
class FlowExplainer extends ConsumerWidget {
  const FlowExplainer({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const FlowExplainer());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final perSpin = Economy.basePerCycle(g, 0);
    // The three stations as they look now, in the order dreams go.
    Widget step(StationRef at, Resource r, String name, String text) =>
        Expanded(
          child: PicTile(
            onTap: () => ResourceSheet.open(context, r),
            picture: IslandPic(stationPicture(g, at), height: 76),
            height: 76,
            accent: r.color,
            name: name,
            line: text,
            extra: [
              const SizedBox(height: 4),
              Center(child: r.iconWidget(size: 26)),
            ],
          ),
        );
    const arrow = Padding(
      padding: EdgeInsets.symmetric(horizontal: 1),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 18,
        color: Palette.moonGold,
      ),
    );
    return ListView(
      key: const Key('flow-explainer'),
      shrinkWrap: true,
      padding: const EdgeInsets.only(right: 8),
      children: [
        const SheetTitle('How the town works'),
        const SizedBox(height: 4),
        // Large words shrink with their pictures: three stay side by side.
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                step(
                  const StationRef(StationId.well),
                  Resource.moonlight,
                  '1. The Moon Well',
                  'Tap: moonlight',
                ),
                arrow,
                step(
                  const StationRef.loom(0),
                  Resource.dreams,
                  '2. The Dream Looms',
                  'Tap: spin dreams',
                ),
                arrow,
                step(
                  const StationRef(StationId.post),
                  Resource.dreamlight,
                  tr('3. The {0}', [
                    stationName(g, const StationRef(StationId.post)),
                  ]),
                  'Tap: send, get paid',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LumaPortrait(size: 56, mood: LumaMood.happy),
            const SizedBox(width: 10),
            Expanded(
              child: Txt(
                tr(
                  'One spin makes {0} {1}. Spend dreamlight on upgrades and keepers: keepers tap for you, even while you are away!',
                  [formatNumber(perSpin), perSpin == 1 ? 'dream' : 'dreams'],
                ),
                key: const Key('spin-a-house'),
                style: baloo(15, weight: 600),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
