import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/stargarden.dart';
import '../../game/engine/social.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import 'resources.dart';
import 'station_cards.dart';
import '../../ui/widgets/txt.dart';

/// One line of "where does this number come from" (1.5): a start value,
/// then things that multiply it.
@immutable
class Factor {
  const Factor(this.label, this.value, {this.start = false});

  final String label;
  final double value;

  /// The first line: an amount, not a multiplier.
  final bool start;

  /// Small amounts keep two decimals (1.5 a second is not "1").
  String get text => '${start ? '' : 'x'}${factorText(value)}';

  static String factorText(double v) => formatRate(v);
}

/// A number and the factors that multiply up to it.
class Breakdown {
  Breakdown(this.title, this.unit, this.total, List<Factor> all)
    : factors = [
        // Lines that change nothing are left out.
        for (final f in all)
          if (f.start || (f.value - 1).abs() > 1e-9) f,
      ];

  final String title;
  final String unit;
  final double total;
  final List<Factor> factors;

  String get totalText => Factor.factorText(total);

  double get product => factors.fold(1, (a, f) => a * f.value);

  static List<Factor> _now(GameState g, StationId id, int ms) => [
    Factor(
      skillName(id),
      Pipeline.skillActive(g, id, ms) ? Pipeline.skillMultiplier(g) : 1,
    ),
    Factor(
      'Lantern',
      Pipeline.lanternActive(g, id, ms) ? Stations.lanternMultiplier : 1,
    ),
  ];

  /// What a station makes a second, from its base up.
  static Breakdown? station(GameState g, StationRef r, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final rates = Engine.stationRates(g, now);
    switch (r.station) {
      case StationId.well:
        final level = Pipeline.wellLevel(g);
        final base = Stations.wellBaseRate;
        final atLevel =
            Pipeline.wellRate(g) /
            base /
            Pipeline.milestones(level) /
            Pipeline.keeperMultiplier(g.well) /
            LandmarkRules.flow(g, StationId.well) /
            Perks.value(g, PerkEffect.wellRateMult);
        return Breakdown('Moon Well', 'moonlight/s', rates.well, [
          Factor('A new well', base, start: true),
          Factor(tr('Level {0}', [level]), atLevel),
          Factor('Building look', Pipeline.milestones(level)),
          Factor('Helper training', Pipeline.keeperMultiplier(g.well)),
          Factor('Moon Tree', Perks.value(g, PerkEffect.wellRateMult)),
          Factor('Landmarks', LandmarkRules.flow(g, StationId.well)),
          ..._now(g, StationId.well, ms),
          Factor('Mist', Pipeline.slowFactor(g, ms, id: StationId.well)),
          Factor('Your taps', TapRules.factor(g, StationId.well.name, ms)),
        ]);
      case StationId.looms:
        final l = g.looms[r.loom];
        if (!l.owned) return null;
        final def = Engine.loomDef(g, r.loom);
        final m = Economy.milestoneEffect(def, l.level);
        final card = HelperCards.multiplier(g, def.id);
        final wind = TownRules.windMultiplier(g, r.loom);
        return Breakdown(def.title, 'dreams/s', rates.looms[r.loom], [
          Factor('Level 1', def.output / def.cycleSeconds, start: true),
          Factor(tr('Level {0}', [l.level]), l.level.toDouble()),
          Factor(
            'Milestones: faster spins',
            def.cycleSeconds / m.cycle * m.multiplier,
          ),
          Factor(tr('{0}’s card', [def.helperName]), card),
          Factor('Wind from the neighbours', wind),
          Factor(
            'Spun by hand (Moon Tree)',
            l.hasHelper ? 1 : Perks.value(g, PerkEffect.manualMult),
          ),
          Factor('Moon Tree', Perks.value(g, PerkEffect.loomSpinMult)),
          if (l.legacy > 0)
            Factor(
              'The merged looms',
              1 + l.legacy / Economy.ownCapacity(g, r.loom),
            ),
          ..._now(g, StationId.looms, ms),
          Factor('Jammed', Pipeline.slowFactor(g, ms, loom: r.loom)),
          Factor('Your taps', TapRules.factor(g, 'loom_${r.loom}', ms)),
        ]);
      case StationId.post:
        if (!Pipeline.postOpen(g)) return null;
        final per = Pipeline.roundLoad(g) / Pipeline.tripSeconds(g);
        final level = Pipeline.postLevel(g);
        const one = Stations.postBaseLoad / Stations.postTripSeconds;
        final speed = 1 + Stations.speedStep * g.post.speed;
        final rest =
            Pipeline.milestones(level) *
            Pipeline.keeperMultiplier(g.post) *
            LandmarkRules.flow(g, StationId.post) *
            Pipeline.carriers(g) *
            speed;
        return Breakdown(stationName(g, r), 'dreams/s delivered', rates.post, [
          Factor('One new carrier', one, start: true),
          Factor(tr('Level {0} and the Moon Tree', [level]), per / one / rest),
          Factor('Building look', Pipeline.milestones(level)),
          Factor('Helper training', Pipeline.keeperMultiplier(g.post)),
          Factor(
            tr('{0} carriers', [Pipeline.carriers(g)]),
            Pipeline.carriers(g).toDouble(),
          ),
          Factor('Comfier slippers', speed),
          ..._now(g, StationId.post, ms),
          Factor('Mist', Pipeline.slowFactor(g, ms, id: StationId.post)),
          Factor('Your taps', TapRules.factor(g, StationId.post.name, ms)),
          Factor('Wind', Pipeline.windAt(g, ms)),
          Factor(
            'Bottler',
            Pipeline.lineRunning(g, ms) ? Pipeline.bottle(g) : 1,
          ),
          Factor('Landmarks', LandmarkRules.flow(g, StationId.post)),
        ]);
      default:
        return null;
    }
  }

  /// What the town earns a second: the slowest step's flow, then every
  /// multiplier on it. [byHand] as if every station were kept busy.
  static Breakdown income(GameState g, DateTime now, {required bool byHand}) {
    final ms = now.millisecondsSinceEpoch;
    final rates = Engine.stationRates(g, now, automatedOnly: !byHand);
    double perk(PerkEffect e, {int? param}) =>
        param == null ? Perks.value(g, e) : Perks.value(g, e, param: param);
    return Breakdown(
      byHand ? 'Dreamlight, with steady taps' : 'Dreamlight a second',
      'dreamlight/s',
      rates.income * HomecomingRules.glowNow(g),
      [
        Factor('Dreams delivered a second', rates.flow, start: true),
        Factor(
          tr('{0} moonstones', [formatNumber(g.moonstones.toDouble())]),
          1 + Economy.moonstoneBonus(g) * g.moonstones,
        ),
        Factor('Town buildings', Economy.supportMultiplier(g)),
        Factor('Golden loom', g.goldenLoom ? Balance.goldenLoomMultiplier : 1),
        Factor('Friends', Economy.inviteMultiplier(g.friendsWhoCount)),
        Factor(
          'Moon Tree',
          perk(PerkEffect.incomeMult) *
              perk(PerkEffect.townIncomeMult, param: g.town),
        ),
        for (final d in Venues.all)
          Factor(VenueRules.face(g, d).name, VenueRules.share(g, d)),
        Factor('Keepsake Museum', VenueRules.keepsakes(g)),
        Factor('Dream Archive', VenueRules.archive(g)),
        Factor('Landmarks', LandmarkRules.multiplier(g)),
        Factor('Decorations', DecorRules.multiplier(g)),
        Factor('Dream Diary', DiaryRules.bonus(g)),
        Factor('Last night’s dream', BedtimeRules.income(g)),
        Factor('The Sleepsea', SeaRules.townBonus(g)),
        Factor('The Stargarden', GardenRules.townBonus(g)),
        Factor('The Hourglass Dunes', DunesRules.townBonus(g)),
        Factor('2x boost', ms < g.boostEndMs ? Balance.boostMultiplier : 1),
        Factor('Welcome home', HomecomingRules.glowNow(g)),
        Factor('This moment', Economy.timeMultiplier(g, now)),
        Factor(
          'Polisher',
          Pipeline.lineRunning(g, ms) ? Pipeline.polish(g) : 1,
        ),
        Factor('Market prices', Pipeline.marketFactor(g, ms)),
      ],
    );
  }
}

/// "Where does this come from?" in a sheet, from a long press on a stat.
class BreakdownSheet extends ConsumerWidget {
  const BreakdownSheet({super.key, required this.of, this.resource});

  final Breakdown? Function(GameState g, DateTime now) of;

  /// Its resource, explained one tap further.
  final Resource? resource;

  static Future<void> open(
    BuildContext context,
    Breakdown? Function(GameState g, DateTime now) of, {
    Resource? resource,
  }) => showGameSheet<void>(
    context,
    (_) => BreakdownSheet(of: of, resource: resource),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final b = of(g, ref.read(gameProvider.notifier).now);
    if (b == null) return const SheetTitle('Nothing here yet');
    return ListView(
      key: const Key('breakdown'),
      shrinkWrap: true,
      children: [
        SheetTitle(b.title),
        Txt(
          'Where this number comes from:',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 8),
        for (final f in b.factors)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
            child: Row(
              children: [
                Expanded(child: Txt(f.label, style: baloo(15))),
                Txt(f.text, style: baloo(15, weight: 700).tabular),
              ],
            ),
          ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            children: [
              Expanded(child: Txt('Together', style: baloo(16, weight: 800))),
              Txt(
                tr('{0} {1}', [b.totalText, b.unit]),
                key: const Key('breakdown-total'),
                style: baloo(16, weight: 800, color: Palette.moonGold).tabular,
              ),
            ],
          ),
        ),
        if (resource != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('breakdown-resource'),
              onPressed: () => ResourceSheet.open(context, resource!),
              icon: resource!.iconWidget(),
              label: Txt(tr('What is {0}?', [resource!.title.toLowerCase()])),
            ),
          ),
      ],
    );
  }
}
