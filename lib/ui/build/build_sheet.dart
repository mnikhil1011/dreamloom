import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../shop/gifts.dart' show WatchLabel;
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/choices.dart';
import '../../config/growth.dart';
import '../../config/landmarks.dart';
import '../../config/roster.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/station_cards.dart' show GuideTarget;
import '../islands/island_art.dart';
import '../screens/dialogs.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'builder_look.dart';
import 'choices_ui.dart';
import 'landmark_sheet.dart';

/// One building site: what it will be, the price and the time; then the
/// builder at work, and how to hurry them. It closes itself once done.
class BuildSheet extends ConsumerStatefulWidget {
  const BuildSheet({super.key, required this.id});

  final String id;

  static Future<void> open(BuildContext context, String id) =>
      switch (Landmarks.of(id)) {
        final d? => LandmarkSheet.open(context, d),
        null => showGameSheet<void>(context, (_) => BuildSheet(id: id)),
      };

  @override
  ConsumerState<BuildSheet> createState() => _BuildSheetState();
}

class _BuildSheetState extends ConsumerState<BuildSheet> {
  /// What to put on a plot with a choice; the one that suits until tapped.
  String? _pick;

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final job = GrowthRules.jobAt(g, id);
    ref.listen(gameProvider.select((m) => m.game!), (prev, next) {
      final was = prev != null && GrowthRules.jobAt(prev, id) != null;
      if (was && GrowthRules.jobAt(next, id) == null) {
        final route = ModalRoute.of(context);
        if (route?.isCurrent ?? false) Navigator.of(context).pop();
      }
    });
    final def = Roster.byId[id];
    final look = job?.kind == BuildKind.look || def == null;
    final stage = def == null ? null : GrowthRules.stage(g, def);
    final suits = GrowthRules.suits(g, id);
    final choosing =
        suits != null && job == null && stage == BuildingStage.open;
    final pick = _pick ?? suits?.id;
    final swap = job?.kind == BuildKind.swap;
    return SingleChildScrollView(
      key: const Key('build-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(buildingName(g, id)),
          if (choosing) ...[
            Txt('Pick one!', style: baloo(18, weight: 800)),
            const SizedBox(height: 4),
            ChoiceCards(
              id: id,
              picked: pick!,
              onPick: (p) => setState(() => _pick = p),
            ),
          ] else ...[
            IslandPic(
              buildingPicture(g, id),
              height: 150,
              silhouette: stage == BuildingStage.locked,
              mist: const Color(0xFF6F66B8),
            ),
            const SizedBox(height: 8),
            Txt(
              look
                  ? 'A new look, and twice the work done!'
                  : swap
                  ? 'Something new for this plot. It works on until then!'
                  : job != null && Roster.venueOf(id) != null
                  ? VenueRules.face(g, Roster.venueOf(id)!).line
                  : def.line,
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            ),
          ],
          const SizedBox(height: 12),
          if (job != null)
            JobPanel(job: job)
          else if (stage == BuildingStage.locked)
            Txt(
              tr('Opens at Town Level {0}', [def!.level]),
              key: const Key('build-locked'),
              style: baloo(18, weight: 800, color: Palette.moonGold),
            )
          else if (def != null && stage == BuildingStage.open)
            _Plan(def: def, pick: choosing ? pick : null),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

/// Before the work: how long, how much, and who could do it.
class _Plan extends ConsumerWidget {
  const _Plan({required this.def, this.pick});

  final BuildingDef def;
  final String? pick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.schedule_rounded, color: Palette.textDim),
            const SizedBox(width: 6),
            Txt(
              formatDuration(
                Duration(seconds: GrowthRules.buildSeconds(g, def).ceil()),
              ),
              key: const Key('build-time'),
              style: baloo(16, weight: 700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GuideTarget(
          kind: 'upgrade',
          child: BuildButton(def: def, big: true, pick: pick),
        ),
        if (GrowthRules.freeBuilders(g) == 0) ...[
          const SizedBox(height: 12),
          BuildersRow(
            onJob: (id) {
              Navigator.of(context).pop();
              BuildSheet.open(context, id);
            },
          ),
        ],
      ],
    );
  }
}

/// Build, with the price; or why not yet.
class BuildButton extends ConsumerWidget {
  const BuildButton({
    super.key,
    required this.def,
    this.big = false,
    this.pick,
  });

  final BuildingDef def;

  /// What to put on a plot with a choice. Without one the button opens
  /// the plot's sheet to choose.
  final String? pick;
  final bool big;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final choose = pick == null && Choices.of(def.id).isNotEmpty;
    return BuyButton(
      key: Key('${choose ? 'choose' : 'build'}-${def.id}'),
      minWidth: big ? 200 : 96,
      maxWidth: big ? 280 : 150,
      label: 'Build',
      semanticLabel: tr('Build the {0}', [tr(def.name)]),
      cost: GrowthRules.buildCost(g, def),
      have: g.dreamlight,
      format: (v) => Economy.format(v, g),
      lockedText: GrowthRules.freeBuilders(g) == 0 ? 'Builders busy' : null,
      onBuy: () => choose
          ? BuildSheet.open(context, def.id)
          : c.buildPlot(def, pick: pick),
    );
  }
}

/// A builder at work: how long still, and the ways to hurry.
class JobPanel extends ConsumerWidget {
  const JobPanel({super.key, required this.job});

  final BuildJob job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final gems = GrowthRules.skipGems(g, job.id, c.now) ?? 0;
    final tea = GrowthRules.teaLeft(g, c.now);
    final long =
        GrowthRules.left(job, c.now) > const Duration(minutes: 30) ||
        tea > Duration.zero;
    return Column(
      key: const Key('job-panel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SoftBar(value: GrowthRules.progress(job, c.now), height: 14),
        const SizedBox(height: 6),
        Txt(
          formatDuration(GrowthRules.left(job, c.now)),
          key: const Key('job-left'),
          style: baloo(20, weight: 800).tabular,
        ),
        const SizedBox(height: 8),
        if (gems == 0)
          PopButton(
            key: const Key('job-finish'),
            minWidth: 200,
            maxWidth: 280,
            color: const Color(0xFF8FE3B0),
            onPressed: () => c.finishBuild(job.id),
            child: Txt(
              'Finish now: free!',
              style: baloo(17, weight: 800, color: Palette.skyTop),
            ),
          )
        else
          BuyButton(
            key: const Key('job-finish'),
            minWidth: 200,
            maxWidth: 280,
            label: 'Finish now',
            cost: gems.toDouble(),
            have: g.stars.toDouble(),
            format: formatNumber,
            icon: 'cur_star',
            onBuy: () async {
              if (await confirmSpend(
                context,
                ref,
                what: tr('Finish the building now.'),
                price: tr('{0} gems', [gems]),
                big: gems >= Balance.confirmStars,
              )) {
                c.finishBuild(job.id);
              }
            },
          ),
        if (GrowthRules.canCut(g, job.id, c.now)) ...[
          const SizedBox(height: 10),
          PopButton(
            key: const Key('job-ad'),
            minWidth: 200,
            maxWidth: 280,
            color: Palette.aurora[0],
            onPressed: () => c.cutBuildWithAd(job.id),
            child: WatchLabel(
              free: g.removeAds,
              text: GrowthRules.left(job, c.now).inSeconds <= Builders.adSeconds
                  ? tr(
                      g.removeAds ? 'Finish now, free' : 'Finish now: watch ad',
                    )
                  : tr(
                      g.removeAds
                          ? '{0} min less, free'
                          : '{0} min less: watch ad',
                      [(Builders.adSeconds / 60).round()],
                    ),
            ),
          ),
        ],
        if (tea > Duration.zero) ...[
          const SizedBox(height: 10),
          Txt(
            tr('Moon tea: x{0} for {1}', [
              Builders.teaSpeed.round(),
              formatDuration(tea),
            ]),
            key: const Key('tea-on'),
            style: baloo(15, weight: 700, color: Palette.moonGold),
          ),
        ] else if (long) ...[
          const SizedBox(height: 10),
          BuyButton(
            key: const Key('job-tea'),
            minWidth: 200,
            maxWidth: 280,
            label: tr('Moon tea: all builders x{0} for an hour', [
              Builders.teaSpeed.round(),
            ]),
            cost: Builders.teaGems.toDouble(),
            have: g.stars.toDouble(),
            format: formatNumber,
            icon: 'cur_star',
            color: const Color(0xFFB98CFF),
            onBuy: () async {
              if (await confirmSpend(
                context,
                ref,
                what: tr('Every builder works {0} times as fast for an hour.', [
                  Builders.teaSpeed.round(),
                ]),
                price: tr('{0} gems', [Builders.teaGems]),
                big: true,
              )) {
                c.brewTea();
              }
            },
          ),
        ],
      ],
    );
  }
}
