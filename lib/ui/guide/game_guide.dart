import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';

import '../../core/number_format.dart';
import '../../game/model/game_state.dart';
import '../home/resources.dart';
import '../widgets/common.dart';
import '../widgets/pulse.dart';
import '../widgets/txt.dart';
import 'how_things_work.dart';

/// The page of the currency guide: one place, or everything that travels.
enum GuidePage { town, sleepsea, stargarden, dunes, all }

/// The "i" (1.6): every currency and system of the game, explained any
/// time. Beside the currency row of every place and on the world map.
class GuideButton extends ConsumerWidget {
  const GuideButton({super.key, this.page = GuidePage.town});

  final GuidePage page;

  /// Currencies the player has but the button hasn't glowed for yet.
  static Iterable<Resource> fresh(GameState g) =>
      g.tutorialStep < GameState.tutorialDone
      ? const []
      : Resource.values.where(
          (r) => r.earned(g) && !g.hintsSeen.contains(r.glowHint),
        );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glow = ref.watch(
      gameProvider.select((m) => m.game != null && fresh(m.game!).isNotEmpty),
    );
    return IconButton(
      key: const Key('guide-button'),
      tooltip: tr('What is what?'),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      onPressed: () => GameGuide.open(context, page: page),
      icon: PulseRing(
        active: glow,
        spread: 8,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xD917143E),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.info_rounded, size: 26, color: Palette.text),
        ),
      ),
    );
  }
}

/// The guide itself: "Currencies" (a page per place, and one for all
/// islands) and "How things work" (a line for every system).
class GameGuide extends ConsumerStatefulWidget {
  const GameGuide({super.key, this.page = GuidePage.town, this.tab = 0});

  final GuidePage page;
  final int tab;

  static Future<void> open(
    BuildContext context, {
    GuidePage page = GuidePage.town,
    int tab = 0,
  }) => showGameSheet<void>(context, (_) => GameGuide(page: page, tab: tab));

  @override
  ConsumerState<GameGuide> createState() => _GameGuideState();
}

class _GameGuideState extends ConsumerState<GameGuide> {
  late GuidePage _page = widget.page;

  @override
  void initState() {
    super.initState();
    // The button has done its glowing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(gameProvider.notifier).logGuide(widget.page.name);
      final g = ref.read(gameProvider).game!;
      final c = ref.read(gameProvider.notifier);
      for (final r in GuideButton.fresh(g).toList()) {
        c.markHint(r.glowHint);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return DefaultTabController(
      length: 2,
      initialIndex: widget.tab,
      child: Column(
        key: const Key('game-guide'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetTitle('What is what?'),
          TabBar(
            labelColor: Palette.moonGold,
            unselectedLabelColor: Palette.text,
            indicatorColor: Palette.moonGold,
            labelStyle: baloo(15, weight: 700),
            tabs: const [
              Tab(key: Key('guide-tab-currencies'), child: _Fit('Currencies')),
              Tab(key: Key('guide-tab-how'), child: _Fit('How things work')),
            ],
          ),
          Flexible(
            child: SizedBox(
              height: 560,
              child: TabBarView(children: [_currencies(g), _HowList(g)]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currencies(GameState g) {
    final now = ref.read(gameProvider.notifier).now;
    final islands = [
      for (final d in Islands.all)
        if (islandNamed(g, d.id, now)) d,
    ];
    return ListView(
      key: const Key('guide-currencies'),
      padding: const EdgeInsets.only(top: 10, right: 8),
      children: [
        // With only the town there is nothing to choose.
        if (islands.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 8,
              children: [
                _pageChip(GuidePage.town, 'Dream town'),
                for (final d in islands)
                  _pageChip(GuidePage.values[d.id.index + 1], d.name),
                _pageChip(GuidePage.all, 'All islands'),
              ],
            ),
          ),
        ...switch (_page) {
          GuidePage.town => _town(g),
          GuidePage.all => _all(g, now),
          _ => _island(g, Islands.all[_page.index - 1], now),
        },
      ],
    );
  }

  Widget _pageChip(GuidePage p, String label) => ChoiceChip(
    key: Key('guide-page-${p.name}'),
    label: Txt(label, style: baloo(14, weight: 700)),
    selected: _page == p,
    onSelected: (_) => setState(() => _page = p),
  );

  List<Widget> _town(GameState g) => [
    FlowDrawing(howTo('flow').draw),
    const SizedBox(height: 6),
    Txt(
      'Spend dreamlight on upgrades and keepers. Dawn turns a good night '
      'into moonstones.',
      style: baloo(14, color: Palette.textDim),
    ),
    const SizedBox(height: 6),
    for (final r in Resource.town)
      if (r.earned(g) || r.index <= Resource.dreamlight.index)
        CurrencyRow(resource: r)
      else
        const _Mystery('Something you have not found yet'),
  ];

  List<Widget> _island(GameState g, IslandDef d, DateTime now) => [
    if (g.islands.visited.contains(d.id)) ...[
      Txt(d.what, style: baloo(15)),
      const SizedBox(height: 8),
      if (d.id == IslandId.sleepsea) ...[
        FlowDrawing(howTo('dives').draw),
        const SizedBox(height: 6),
        Txt(
          'Plant pearls for deepglow, or send them home for the looms. Dawn '
          'takes nothing here.',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 6),
      ],
      if (d.id == IslandId.stargarden) ...[
        FlowDrawing(howTo('crosses').draw),
        const SizedBox(height: 6),
        Txt(
          'Harvest for stardust, cross stars for new kinds, and place them '
          'in the sky to lift every place. Dawn takes nothing here.',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 6),
      ],
      if (d.id == IslandId.dunes) ...[
        FlowDrawing(howTo('caravans').draw),
        const SizedBox(height: 6),
        Txt(
          'Glimmer sand opens the way further out. Sleep sand and saved time '
          'help every other place. Dawn takes nothing here.',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 6),
      ],
      for (final r in Resource.of(d.id))
        if (r.earned(g))
          CurrencyRow(resource: r)
        else
          const _Mystery('Something you have not found yet'),
    ] else
      _Mystery(d.teaser),
  ];

  List<Widget> _all(GameState g, DateTime now) => [
    FlowDrawing(howTo('islands').draw),
    const SizedBox(height: 8),
    Txt(
      'Stars and moon shards are shared by every place.',
      style: baloo(15, weight: 700),
    ),
    // What travels between the places the player knows.
    for (final (icon, title, text, a, b) in _links)
      if (_known(g, a) && _known(g, b))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: GameIcon(icon, size: 28),
          title: Txt(title, style: baloo(15, weight: 700)),
          subtitle: Txt(text, style: baloo(14, color: Palette.textDim)),
        ),
    for (final d in Islands.all)
      if (g.islands.visited.contains(d.id))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.public_rounded, color: Color(d.color)),
          title: Txt(d.name, style: baloo(15, weight: 800)),
          subtitle: Txt(d.what, style: baloo(14, color: Palette.textDim)),
        )
      else
        _Mystery(
          islandNamed(g, d.id, now) ? d.teaser : 'Somewhere past the mist…',
        ),
  ];
}

bool _known(GameState g, IslandId? id) =>
    id == null || g.islands.visited.contains(id);

/// Icon, from and to, what it does; and the two places it needs.
const List<(String, String, String, IslandId?, IslandId?)> _links = [
  (
    'cur_moonstone',
    'Dream town → Sleepsea',
    'Every Dawn sends a Dawn tide: a free dive.',
    null,
    IslandId.sleepsea,
  ),
  (
    'cur_pearl',
    'Sleepsea → Dream town',
    'Pearls set into the looms, and each sea rank, lift every dream.',
    IslandId.sleepsea,
    null,
  ),
  (
    'cur_star_seeds',
    'Dream town → Stargarden',
    'Falling stars caught in town become seeds.',
    null,
    IslandId.stargarden,
  ),
  (
    'cur_pearl',
    'Sleepsea → Stargarden',
    'Pearls grow the sea stars.',
    IslandId.sleepsea,
    IslandId.stargarden,
  ),
  (
    'cur_starfruit',
    'Stargarden → Dream town',
    'Star looms, awake keepers and quicker research.',
    IslandId.stargarden,
    null,
  ),
  (
    'cur_starfruit',
    'Stargarden → Sleepsea',
    'Starlight takes the Bell to the Starlit Deep.',
    IslandId.stargarden,
    IslandId.sleepsea,
  ),
  (
    'cur_stardust',
    'Stargarden → Hourglass Dunes',
    'Finished constellations show the caravans new roads.',
    IslandId.stargarden,
    IslandId.dunes,
  ),
  (
    'cur_glimmer',
    'Every place → Hourglass Dunes',
    'Dreams, pearls and starfruit ride along and make a load worth more.',
    null,
    IslandId.dunes,
  ),
  (
    'cur_sleep_sand',
    'Hourglass Dunes → every place',
    'Sleep sand: more sleepers, a brighter reef, faster stars.',
    IslandId.dunes,
    null,
  ),
  (
    'cur_time',
    'Hourglass Dunes → every place',
    'The Great Hourglass moves one place ahead at once.',
    IslandId.dunes,
    null,
  ),
];

class _Fit extends StatelessWidget {
  const _Fit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Txt(text));
}

/// Something not met yet: only a "?", so nothing is spoiled.
class _Mystery extends StatelessWidget {
  const _Mystery(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.help_rounded, size: 28, color: Palette.textDim),
    title: Txt(text, style: baloo(14, color: Palette.textDim)),
  );
}

/// One currency in the guide: how much there is and what it is for; a tap
/// opens its card. New ones carry a dot until opened.
class CurrencyRow extends ConsumerWidget {
  const CurrencyRow({super.key, required this.resource});

  final Resource resource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = resource;
    final (amount, isNew) = ref.watch(
      gameProvider.select(
        (m) => (
          r.amount(m.game!),
          r.earned(m.game!) && !m.game!.hintsSeen.contains(r.guideHint),
        ),
      ),
    );
    return ListTile(
      key: Key('guide-${r.name}'),
      contentPadding: EdgeInsets.zero,
      leading: Badge(
        key: Key('guide-new-${r.name}'),
        isLabelVisible: isNew,
        smallSize: 9,
        child: r.iconWidget(size: 28),
      ),
      title: Txt(
        tr('{0}: {1}', [r.title, formatNumber(amount)]),
        style: baloo(15, weight: 700).tabular,
      ),
      subtitle: Txt(r.use, style: baloo(14, color: Palette.textDim)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Palette.textDim),
      onTap: () {
        ref.read(gameProvider.notifier).markHint(r.guideHint);
        ResourceSheet.open(context, r);
      },
    );
  }
}

class _HowList extends ConsumerWidget {
  const _HowList(this.g);

  final GameState g;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final known = [
      for (final h in howThingsWork)
        if (h.known(g)) h,
    ];
    return ListView(
      key: const Key('guide-how'),
      padding: const EdgeInsets.only(top: 6, right: 8),
      children: [
        for (final h in known)
          ExpansionTile(
            key: Key('guide-how-${h.id}'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            shape: const Border(),
            leading: Badge(
              isLabelVisible: !g.hintsSeen.contains(h.hint),
              smallSize: 9,
              child: Icon(h.icon, color: Palette.moonGold),
            ),
            title: Txt(h.title, style: baloo(15, weight: 700)),
            onExpansionChanged: (_) =>
                ref.read(gameProvider.notifier).markHint(h.hint),
            children: [
              Txt(h.line, style: baloo(15)),
              if (h.draw.isNotEmpty) ...[
                const SizedBox(height: 10),
                FlowDrawing(h.draw),
              ],
            ],
          ),
        if (known.length < howThingsWork.length)
          const _Mystery('More shows up here as you find it.'),
      ],
    );
  }
}
