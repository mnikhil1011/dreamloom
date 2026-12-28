import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import '../islands/island_parts.dart' show HudPill;
import '../widgets/common.dart';
import '../widgets/txt.dart';
import '../world/crew.dart' show Goods;
import 'calm.dart';
import 'station_cards.dart' show StationRef, mapRequestProvider;
import 'station_pictures.dart';

const _slowColor = Color(0xFFFF9F5A);

/// How the town earns, step by step (1.9.1): moonlight, then dreams, then
/// dreamlight. How much of each waits, how fast each step is, and which
/// one holds the others up.
@immutable
class MoneyFlow {
  const MoneyFlow._({
    required this.moon,
    required this.dreams,
    required this.rates,
    required this.income,
    required this.hand,
    required this.slow,
    required this.named,
  });

  factory MoneyFlow.of(GameState g, DateTime now) {
    final r = Engine.stationRates(g, now, automatedOnly: true);
    final hand = {
      if (!g.well.keeper) StationId.well,
      if (!g.looms.any((l) => l.hasHelper)) StationId.looms,
      if (!g.post.keeper) StationId.post,
    };
    final speeds = [r.well, r.loomsTotal, r.post]..sort();
    return MoneyFlow._(
      moon: g.well.stock,
      dreams: g.porch,
      rates: r,
      income: r.income * HomecomingRules.glowNow(g),
      hand: hand,
      // Equal steps are all well.
      slow: hand.isEmpty && speeds[0] < speeds[1] * 0.98 ? r.bottleneck : null,
      named: g.growth.level < namesUntil,
    );
  }

  /// Under this Town Level the steps say their names, then their speed.
  static const int namesUntil = 4;

  /// Moonlight and dreams waiting.
  final double moon;
  final double dreams;
  final StationRates rates;
  final double income;

  /// Steps that nobody works at yet but the player.
  final Set<StationId> hand;

  /// The step slower than the others.
  final StationId? slow;
  final bool named;

  double rate(StationId id) => switch (id) {
    StationId.well => rates.well,
    StationId.looms => rates.loomsTotal,
    _ => rates.post,
  };

  static const steps = [StationId.well, StationId.looms, StationId.post];
}

/// The way from moonlight to dreamlight under the counter, always in sight.
/// Each step comes in when it first makes something; a tap flies to it.
class FlowStrip extends ConsumerWidget {
  const FlowStrip({super.key});

  /// How much of the screen it takes, with its margin.
  static const double height = 48;

  /// Where the bars end: the counter and this strip.
  static const double hud = 58 + height;

  /// Whether step [id] ever made anything.
  static bool met(GameState g, StationId id) =>
      !Calm.learning(g) ||
      switch (id) {
        StationId.well => g.stats.wellDraws > 0 || g.well.stock > 0,
        StationId.looms => g.porch > 0 || g.totalEarned > 0,
        _ => g.totalEarned > 0,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    // Welcome back needs the room.
    if (ref.watch(gameProvider.select((m) => m.welcomeBack != null))) {
      return const SizedBox.shrink();
    }
    final now = ref.read(gameProvider.notifier).now;
    final f = MoneyFlow.of(g, now);
    final learning = Calm.learning(g);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // A small phone with large text: pictures and numbers only.
    final short =
        MediaQuery.sizeOf(context).width < 380 &&
        MediaQuery.textScalerOf(context).scale(10) > 13;
    String fmt(double v) => Economy.format(v, g);

    Widget step(StationId id) {
      final slow = f.slow == id;
      final hand = !learning && f.hand.contains(id);
      final (icon, name, top) = switch (id) {
        StationId.well => (Goods.moon, 'Moonlight', fmt(f.moon)),
        StationId.looms => (Goods.dream, 'Dreams', fmt(f.dreams)),
        _ => (
          'cur_dreamlight',
          'Dreamlight',
          f.income > 0 ? '+${fmt(f.income)}/s' : fmt(g.dreamlight),
        ),
      };
      final line = slow
          ? tr('Slowest')
          : hand
          ? tr('By hand')
          : f.named || id == StationId.post
          ? tr(name)
          : '+${fmt(f.rate(id))}/s';
      final met = FlowStrip.met(g, id);
      final pill = HudPill(
        key: Key('flow-${id.name}'),
        radius: 14,
        edge: slow ? _slowColor : const Color(0x4DF4F1FF),
        padding: const EdgeInsets.fromLTRB(5, 2, 6, 2),
        child: Row(
          children: [
            icon == 'cur_dreamlight'
                ? const GameIcon('cur_dreamlight', size: 26)
                : SizedBox(
                    width: 26,
                    child: IslandPic('props/$icon', height: 26),
                  ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (text, bold) in [
                    (top, true),
                    if (!short || slow) (line, false),
                  ])
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Txt(
                        text,
                        maxLines: 1,
                        style: baloo(
                          bold ? 15 : 14,
                          weight: bold || slow ? 800 : 600,
                          height: 1.2,
                          color: slow && !bold
                              ? _slowColor
                              : hand && !bold
                              ? Palette.moonGold
                              : Palette.text,
                        ).tabular,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
      return Expanded(
        child: AnimatedOpacity(
          opacity: met ? 1 : 0,
          duration: Duration(milliseconds: still ? 0 : 600),
          child: Semantics(
            button: true,
            label: met
                ? [tr(name), top, if (line != tr(name)) line].join(', ')
                : null,
            excludeSemantics: true,
            child: GestureDetector(
              key: Key('flow-tap-${id.name}'),
              behavior: HitTestBehavior.opaque,
              // Luma is showing it herself just now.
              onTap: learning || !met
                  ? null
                  : () => ref
                        .read(mapRequestProvider.notifier)
                        .go(StationRef(id)),
              child: pill,
            ),
          ),
        ),
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Padding(
        key: const Key('flow-strip'),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final id in MoneyFlow.steps) ...[
                if (id != StationId.well)
                  Icon(
                    Icons.arrow_right_rounded,
                    size: 20,
                    color: FlowStrip.met(g, id)
                        ? Palette.moonGold
                        : Colors.transparent,
                  ),
                step(id),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The three steps in a picture each, what goes in and what comes out.
class FlowSteps extends ConsumerWidget {
  const FlowSteps({super.key, this.numbers = true});

  /// Amounts, speeds and buttons; the first look has only the pictures.
  final bool numbers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final f = MoneyFlow.of(g, now);
    String fmt(double v) => Economy.format(v, g);
    final top = MoneyFlow.steps.map(f.rate).fold(0.0, math.max);

    Widget money(String icon, String name) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon == 'cur_dreamlight'
            ? const GameIcon('cur_dreamlight', size: 24)
            : IslandPic('props/$icon', height: 24),
        const SizedBox(width: 4),
        Flexible(child: Txt(name, style: baloo(16, weight: 800))),
      ],
    );

    Widget row(StationId id) {
      final slow = numbers && f.slow == id;
      final hand = f.hand.contains(id);
      final (n, makes, icon, name) = switch (id) {
        StationId.well => (1, 'The Moon Well draws', Goods.moon, 'Moonlight'),
        StationId.looms => (
          2,
          'Looms spin moonlight into',
          Goods.dream,
          'Dreams',
        ),
        _ => (
          3,
          'The Post delivers dreams for',
          'cur_dreamlight',
          'Dreamlight',
        ),
      };
      return Container(
        key: Key('flow-row-${id.name}'),
        padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
        decoration: BoxDecoration(
          color: const Color(0x33170E3D),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: slow ? _slowColor : const Color(0x33F4F1FF),
            width: slow ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: IslandPic(stationPicture(g, StationRef(id)), height: 58),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt('$n. ${tr(makes)}', style: baloo(15, weight: 600)),
                  money(icon, name),
                  if (numbers) ...[
                    const SizedBox(height: 4),
                    SoftBar(
                      value: top <= 0 ? 0 : f.rate(id) / top,
                      height: 8,
                      color: slow ? _slowColor : Palette.aurora[0],
                    ),
                    const SizedBox(height: 2),
                    Txt(
                      hand
                          ? tr('By hand. Hire a helper!')
                          : slow
                          ? tr('Slowest: {0}/s. Upgrade it first!', [
                              fmt(f.rate(id)),
                            ])
                          : id == StationId.well
                          ? tr('{0}/s, {1} waiting', [
                              fmt(f.rate(id)),
                              fmt(f.moon),
                            ])
                          : id == StationId.looms
                          ? tr('{0}/s, {1} waiting', [
                              fmt(f.rate(id)),
                              fmt(f.dreams),
                            ])
                          : tr('{0} dreams/s', [fmt(f.rate(id))]),
                      style: baloo(
                        14,
                        weight: 700,
                        color: slow ? _slowColor : Palette.textDim,
                      ).tabular,
                    ),
                  ],
                ],
              ),
            ),
            if (numbers) ...[
              const SizedBox(width: 8),
              PopButton(
                key: Key('flow-go-${id.name}'),
                minWidth: 60,
                maxWidth: 90,
                outline: !slow && !hand,
                onPressed: () =>
                    ref.read(mapRequestProvider.notifier).go(StationRef(id)),
                child: const Txt('Go'),
              ),
            ],
          ],
        ),
      );
    }

    // Pictures and numbers side by side: past this a word breaks in two.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final id in MoneyFlow.steps) ...[
            if (id != StationId.well)
              const Icon(
                Icons.arrow_drop_down_rounded,
                size: 28,
                color: Palette.moonGold,
              ),
            row(id),
          ],
          const SizedBox(height: 10),
          Txt(
            f.income > 0 && numbers
                ? tr('All together: +{0} dreamlight a second', [fmt(f.income)])
                : tr('Dreamlight is your money. It buys everything!'),
            textAlign: TextAlign.center,
            style: baloo(16, weight: 800, color: Palette.moonGold),
          ),
        ],
      ),
    );
  }
}

/// "How your town earns", from a tap on the dreamlight.
class FlowSheet extends StatelessWidget {
  const FlowSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const FlowSheet());

  @override
  Widget build(BuildContext context) => const Column(
    key: Key('flow-sheet'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SheetTitle('How your town earns'),
      Flexible(child: SingleChildScrollView(child: FlowSteps())),
      SizedBox(height: 8),
    ],
  );
}

/// The same in pictures only, once, right after the tutorial.
class FlowDialog extends ConsumerWidget {
  const FlowDialog({super.key});

  static const hint = 'flow';

  /// Only for a town that has just begun.
  static bool due(GameState g) =>
      !Calm.learning(g) &&
      // Not over an island.
      g.islands.place == null &&
      g.growth.level <= MoneyFlow.namesUntil &&
      !g.hintsSeen.contains(hint);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void done() => ref.read(gameProvider.notifier).markHint(hint);
    return GameDialog(
      key: const Key('flow-dialog'),
      title: 'How your town earns',
      onClose: done,
      centreActions: true,
      content: const FlowSteps(numbers: false),
      actions: [
        PopButton(
          key: const Key('flow-ok'),
          minWidth: 160,
          maxWidth: 240,
          onPressed: done,
          child: const Txt('Got it!'),
        ),
      ],
    );
  }
}
