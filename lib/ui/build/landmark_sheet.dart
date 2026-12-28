import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/landmarks.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../home/town_map.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'build_sheet.dart';
import 'builder_look.dart';
import 'choices_ui.dart';

/// A landmark (1.9): what goes into it and what it brings, before anything
/// is merged; then its present and its levels.
class LandmarkSheet extends ConsumerWidget {
  const LandmarkSheet({super.key, required this.def});

  final GrandWorkDef def;

  static Future<void> open(BuildContext context, GrandWorkDef d) =>
      showGameSheet<void>(context, (_) => LandmarkSheet(def: d));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final job = LandmarkRules.job(g, def.id);
    final state = LandmarkRules.stateOf(g, def.id);
    ref.listen(gameProvider.select((m) => m.game!), (prev, next) {
      final was = prev != null && LandmarkRules.job(prev, def.id) != null;
      if (was && LandmarkRules.job(next, def.id) == null) {
        final route = ModalRoute.of(context);
        if (route?.isCurrent ?? false) Navigator.of(context).pop();
      }
    });
    return SingleChildScrollView(
      key: const Key('landmark-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(LandmarkRules.nameOf(g, def)),
          IslandPic(
            TownMap.landmarkPicture(def, state?.level ?? 1),
            height: state == null ? 150 : 130,
          ),
          const SizedBox(height: 6),
          if (state != null)
            _Standing(def: def, level: state.level)
          else ...[
            Txt(
              def.line,
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            ),
            const SizedBox(height: 10),
            if (job != null)
              JobPanel(job: job)
            else ...[
              _Parts(def: def),
              const SizedBox(height: 10),
              const _Brings(),
              const SizedBox(height: 12),
              _MergeButton(def: def),
            ],
          ],
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

/// What goes in: each building with how far it is.
class _Parts extends ConsumerWidget {
  const _Parts({required this.def});

  final GrandWorkDef def;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return TileGrid(
      tile: 96,
      most: 3,
      children: [
        for (final p in LandmarkRules.parts(g, def))
          PicTile(
            key: Key('part-${p.id}'),
            picture: IslandPic(buildingPicture(g, p.id), height: 58),
            height: 60,
            lit: p.grown >= 1,
            name: buildingName(g, p.id),
            line: p.grown >= 1
                ? tr('Finished!')
                : tr('Lv {0}', [formatCount(buildingLevel(g, p.id) ?? 0)]),
            lineColor: p.grown >= 1 ? Palette.moonGold : Palette.textDim,
            extra: [
              const SizedBox(height: 4),
              SoftBar(value: p.grown),
            ],
          ),
      ],
    );
  }
}

/// What a merge brings, in pictures.
class _Brings extends StatelessWidget {
  const _Brings();

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('landmark-brings'),
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 6,
        children: [
          _chip('cur_moonstone', '+${Landmarks.moonstones}'),
          _chip('cur_star', '+${Landmarks.gems}'),
          _chip(
            'cur_dreamlight',
            tr('+{0}% for the town', [(Landmarks.share * 100).round()]),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Txt(
        'They keep all they made, for good. Then build new ones on their plots!',
        textAlign: TextAlign.center,
        style: baloo(15, weight: 600, color: Palette.textDim, height: 1.25),
      ),
    ],
  );

  static Widget _chip(String icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GameIcon(icon, size: 22),
      const SizedBox(width: 4),
      // Two lines rather than off the edge, with big text.
      Flexible(
        child: Txt(
          text,
          style: baloo(17, weight: 800, color: Palette.moonGold),
        ),
      ),
    ],
  );
}

class _MergeButton extends ConsumerWidget {
  const _MergeButton({required this.def});

  final GrandWorkDef def;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    if (!LandmarkRules.ready(g, def)) {
      final parts = LandmarkRules.parts(g, def);
      return Txt(
        tr('{0} of {1} finished', [
          parts.where((p) => p.grown >= 1).length,
          parts.length,
        ]),
        key: const Key('merge-waits'),
        style: baloo(17, weight: 800, color: Palette.moonGold),
      );
    }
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
                Duration(seconds: LandmarkRules.seconds(g).ceil()),
              ),
              style: baloo(16, weight: 700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BuyButton(
          key: Key('merge-${def.id}'),
          minWidth: 200,
          maxWidth: 280,
          label: 'Merge!',
          cost: LandmarkRules.cost(g, def),
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          lockedText: GrowthRules.freeBuilders(g) == 0 ? 'Builders busy' : null,
          onBuy: () => c.mergeLandmark(def),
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

/// It stands: the present, what it does for the town, the next level.
class _Standing extends ConsumerWidget {
  const _Standing({required this.def, required this.level});

  final GrandWorkDef def;
  final int level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final ready = LandmarkRules.presentReady(g, def, c.now);
    final (many, sum) = LandmarkRules.worth(g, def, g.dreamlight);
    final ten = many >= 10;
    final after = LandmarkRules.lift(level + (ten ? 10 : 1));
    String percent(double v) => ((v - 1) * 100).toStringAsFixed(1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LevelLine(level: level, top: Landmarks.maxLevel),
        Txt(
          tr('The town earns +{0}%', [percent(LandmarkRules.lift(level))]),
          key: const Key('landmark-lift'),
          textAlign: TextAlign.center,
          style: baloo(20, weight: 800, color: Palette.moonGold),
        ),
        const SizedBox(height: 10),
        TileCard(
          lit: ready,
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(
            children: [
              const IslandPic('props/street_gift', height: 50),
              const SizedBox(width: 10),
              Expanded(child: _Present(def: def)),
              const SizedBox(width: 8),
              if (ready)
                PopButton(
                  key: const Key('landmark-take'),
                  onPressed: () => c.takePresent(def),
                  child: const Txt('Take'),
                )
              else
                Txt(
                  formatDuration(LandmarkRules.presentLeft(g, def, c.now)),
                  key: const Key('landmark-next'),
                  style: baloo(15, weight: 700).tabular,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        BuyButton(
          key: const Key('landmark-up'),
          minWidth: 200,
          maxWidth: 280,
          label: LandmarkRules.levelCost(g, def) == null
              ? ''
              : tr('Level +{0}: +{1}%', [ten ? 10 : 1, percent(after)]),
          cost: ten ? sum : LandmarkRules.levelCost(g, def),
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          onBuy: () => c.levelLandmark(def, most: ten ? 10 : 1),
        ),
      ],
    );
  }
}

/// What is in the present: pictures and numbers.
class _Present extends ConsumerWidget {
  const _Present({required this.def});

  final GrandWorkDef def;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final light = LandmarkRules.light(
      g,
      def,
      ref.read(gameProvider.notifier).now,
    );
    final r = LandmarkRules.rewardOf(def.present);
    final rare =
        def.present == LandmarkPresent.rare ||
        def.present == LandmarkPresent.all;
    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (light > 0) _bit('cur_dreamlight', '+${Economy.format(light, g)}'),
        if (r.stars > 0) _bit('cur_star', '+${r.stars}'),
        if (r.shards > 0) _bit('cur_shard', '+${r.shards}'),
        if (r.cards > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IslandPic('props/pick_card', height: 26),
              const SizedBox(width: 3),
              Txt(
                '+${r.cards}',
                style: baloo(16, weight: 800, color: Palette.moonGold),
              ),
            ],
          ),
        if (rare)
          Txt(
            'A rare dream, sooner',
            style: baloo(15, weight: 800, color: Palette.moonGold),
          ),
      ],
    );
  }

  static Widget _bit(String icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GameIcon(icon, size: 20),
      const SizedBox(width: 3),
      Txt(text, style: baloo(16, weight: 800, color: Palette.moonGold)),
    ],
  );
}

/// The landmarks of one kind of building that can be worked for, on top of
/// the Build menu: how many parts are finished.
class LandmarkTiles extends ConsumerWidget {
  const LandmarkTiles({super.key, required this.defs});

  final List<GrandWorkDef> defs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TileHeading('Grand Works'),
        TileGrid(
          children: [
            for (final d in defs)
              () {
                final parts = LandmarkRules.parts(g, d);
                final done = parts.where((p) => p.grown >= 1).length;
                final ready = LandmarkRules.ready(g, d);
                void open() => LandmarkSheet.open(context, d);
                return PicTile(
                  key: Key('landmark-${d.id}'),
                  tapKey: Key('landmark-tap-${d.id}'),
                  onTap: open,
                  picture: IslandPic(
                    TownMap.landmarkPicture(d, 1),
                    height: 86,
                    silhouette: !ready,
                    mist: const Color(0xFF6F66B8),
                  ),
                  height: 88,
                  lit: ready,
                  accent: Palette.moonGold,
                  name: LandmarkRules.nameOf(g, d),
                  line: tr('{0} of {1} finished', [done, parts.length]),
                  lineColor: Palette.moonGold,
                  extra: [
                    const SizedBox(height: 6),
                    SoftBar(
                      value:
                          parts.fold(0.0, (n, p) => n + p.grown) / parts.length,
                      color: Palette.moonGold,
                    ),
                  ],
                  button: PopButton(
                    key: Key('landmark-open-${d.id}'),
                    outline: !ready,
                    onPressed: open,
                    child: Txt(ready ? 'Merge!' : 'Look'),
                  ),
                );
              }(),
          ],
        ),
      ],
    );
  }
}
