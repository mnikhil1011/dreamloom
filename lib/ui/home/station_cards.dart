import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../screens/cards_sheet.dart';
import '../widgets/commission_card.dart';
import '../widgets/common.dart';
import 'breakdown.dart';
import 'building_album.dart';
import 'minigame_entry.dart';
import 'resources.dart';

/// What the station panel shows: a station, one loom, or the Request
/// Board.
@immutable
class StationRef {
  const StationRef(this.station, {this.loom = 0, this.board = false});
  const StationRef.loom(int i) : this(StationId.looms, loom: i);
  const StationRef.board() : this(StationId.market, board: true);

  final StationId station;
  final int loom;
  final bool board;

  /// The map sprite this card belongs to.
  String get spriteId => board
      ? 'board'
      : switch (station) {
          StationId.looms => 'loom_$loom',
          StationId.works => 'works',
          StationId.edge => 'edge',
          _ => station.name,
        };

  /// The station a map sprite id opens, if any.
  static StationRef? fromSprite(String id) {
    if (id.startsWith('loom_')) {
      final i = int.tryParse(id.substring(5));
      return i == null ? null : StationRef.loom(i);
    }
    if (id.startsWith('works')) return const StationRef(StationId.works);
    if (id.startsWith('market')) return const StationRef(StationId.market);
    return switch (id) {
      'well' => const StationRef(StationId.well),
      'post' => const StationRef(StationId.post),
      'lantern' => const StationRef(StationId.lantern),
      'boulevard' => const StationRef(StationId.boulevard),
      'board' => const StationRef.board(),
      'library' => const StationRef(StationId.library),
      'edge' => const StationRef(StationId.edge),
      'gate' => const StationRef(StationId.gate),
      _ => null,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is StationRef &&
      other.station == station &&
      other.loom == loom &&
      other.board == board;

  @override
  int get hashCode => Object.hash(station, loom, board);
}

/// Human names.
String stationName(GameState g, StationRef r) {
  if (r.board) return 'Request Board';
  return switch (r.station) {
    StationId.well => 'Moon Well',
    StationId.looms => Engine.loomDef(g, r.loom).title,
    StationId.post => switch (g.townDef.id) {
      'harbour' => 'Tide Dock',
      'isles' => 'Wind Lift',
      _ => 'Dream Post',
    },
    StationId.lantern => 'Lantern Workshop',
    StationId.works => 'Loomworks',
    StationId.boulevard => 'Sleepwalk Boulevard',
    StationId.market => 'Market Square',
    StationId.library => 'Dream Library',
    StationId.edge => 'Nightmare Edge',
    StationId.gate => 'The Moon Gate',
  };
}

String skillName(StationId id) => switch (id) {
  StationId.well => 'Well surge',
  StationId.looms => 'Loom rush',
  StationId.post => 'Post express',
  _ => 'Skill',
};

String _flowName(GameState g, StationId id) => switch (id) {
  StationId.well => 'The Moon Well',
  StationId.looms => 'The looms',
  _ => 'The ${stationName(g, StationRef(id))}',
};

/// The tip on the slowest step's own card.
String slowingYouText(String name, {bool plural = false}) => plural
    ? '$name are slowing you: upgrade them!'
    : '$name is slowing you: upgrade it!';

/// The tip on the other cards.
String slowestStepText(String name, {bool plural = false}) =>
    '$name ${plural ? 'are' : 'is'} the slowest step.';

/// The card for [selected]: level, rate, the bottleneck, its keeper and
/// skill, and upgrades. [onGo] moves the panel to another station (the
/// bottleneck's "Fix it").
class StationCard extends ConsumerWidget {
  const StationCard({
    super.key,
    required this.selected,
    this.onClose,
    this.onGo,
  });

  final StationRef selected;
  final VoidCallback? onClose;
  final ValueChanged<StationRef>? onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final r = selected;
    final body = <Widget>[];
    final rates = Engine.stationRates(g, now);
    String? level;
    switch (r.station) {
      case _ when r.board:
        body.add(const CommissionPanel());
      case StationId.well:
        level = 'Lv ${StationRules.level(g, StationId.well)}';
        body.addAll(_well(context, g, c, rates));
      case StationId.looms:
        final l = g.looms[r.loom];
        level = l.owned ? 'Lv ${l.level}' : null;
        body.addAll(_loom(context, g, c, rates, r.loom));
      case StationId.post:
        level = 'Lv ${StationRules.level(g, StationId.post)}';
        body.addAll(_post(context, g, c, rates));
      case StationId.lantern:
        level = 'Lv ${StationRules.level(g, StationId.lantern)}';
        body.addAll(_lantern(g, c));
      case StationId.works:
        body.addAll(_works(g, c, now));
      case StationId.boulevard:
        level = 'Lv ${StationRules.level(g, StationId.boulevard)}';
        body.addAll(_townStation(g, c, StationId.boulevard));
      case StationId.market:
        level = 'Lv ${StationRules.level(g, StationId.market)}';
        body.addAll(_market(g, c, now));
      case StationId.library:
        level = 'Lv ${StationRules.level(g, StationId.library)}';
        body.addAll(_library(g, c, now));
      case StationId.edge:
        level = 'Lv ${StationRules.level(g, StationId.edge)}';
        body.addAll(_edge(context, ref, g));
      case StationId.gate:
        body.addAll(_gate(g, c));
    }
    return Column(
      key: Key('card-${r.spriteId}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: stationName(g, r),
                      style: baloo(19, weight: 800),
                    ),
                    if (level != null)
                      TextSpan(
                        text: '  $level',
                        style: baloo(15, weight: 700, color: Palette.moonGold),
                      ),
                  ],
                ),
                key: const Key('card-title'),
              ),
            ),
            IconButton(
              key: const Key('card-close'),
              tooltip: 'Close',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, color: Palette.textDim),
            ),
          ],
        ),
        ...body,
        if (_boostKey(g, r) case final key?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('card-boosts'),
              onPressed: () {
                ref.read(boostFocusProvider.notifier).show(key);
                onClose?.call();
                c.setTab(HomeTabs.upgrades);
              },
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text('See its boosts', style: baloo(14, weight: 700)),
            ),
          ),
      ],
    );
  }

  /// The Upgrades-tab boosts that lift this station, if any are left.
  static String? _boostKey(GameState g, StationRef r) {
    if (r.station != StationId.looms || !g.looms[r.loom].owned) return null;
    if (Engine.loomUpgradeCost(g, r.loom) != null) return 'up-${r.loom}';
    return Engine.globalUpgradeCost(g) != null ? 'up-global' : null;
  }

  // ---------------------------------------------------------- the flow

  Widget _bottleneck(GameState g, StationRates rates, StationId here) {
    if (!Pipeline.postOpen(g)) return const SizedBox.shrink();
    final slow = rates.bottleneck;
    if (slow == here) {
      return _Banner(
        key: const Key('card-bottleneck'),
        color: const Color(0xFFFFB454),
        icon: Icons.warning_amber_rounded,
        text: slowingYouText(
          _flowName(g, here),
          plural: here == StationId.looms,
        ),
      );
    }
    final target = slow == StationId.looms
        ? StationRef.loom(_slowestLoom(g))
        : StationRef(slow);
    return _Banner(
      key: const Key('card-bottleneck-elsewhere'),
      color: Palette.textDim,
      icon: Icons.speed_rounded,
      text: slowestStepText(
        _flowName(g, slow),
        plural: slow == StationId.looms,
      ),
      action: onGo == null ? null : ('Fix it', () => onGo!(target)),
    );
  }

  static int _slowestLoom(GameState g) {
    var best = 0;
    for (var i = 0; i < g.looms.length; i++) {
      if (g.looms[i].owned && g.looms[i].level < g.looms[best].level) best = i;
    }
    return best;
  }

  List<Widget> _well(
    BuildContext context,
    GameState g,
    GameController c,
    StationRates rates,
  ) {
    final w = g.well;
    final cap = Pipeline.wellCap(g);
    return [
      TakesMakes(
        takes: 'nothing',
        makes:
            '${formatNumber(Pipeline.wellRate(g) * Stations.wellCycleSeconds)} moonlight a draw',
      ),
      NextLook(
        id: StationId.well,
        level: StationRules.level(g, StationId.well),
      ),
      _Stat(
        'Draws ${formatNumber(rates.well)} moonlight/s',
        'Bucket ${formatNumber(w.stock)} / ${formatNumber(cap)}',
        of: selected,
        resource: Resource.moonlight,
      ),
      SoftBar(value: cap <= 0 ? 0 : (w.stock / cap).clamp(0.0, 1.0)),
      const SizedBox(height: 6),
      _bottleneck(g, rates, StationId.well),
      _StationUpgrade(id: StationId.well, effect: _effect(g, StationId.well)),
      if (!w.keeper)
        _ActButton(
          label: w.running ? 'Drawing…' : 'Draw moonlight',
          icon: Icons.water_drop_rounded,
          onPressed: w.running ? null : c.tapWell,
        ),
      _keeperRow(g, c, StationId.well),
      _skillRow(g, c, StationId.well),
    ];
  }

  String _effect(GameState g, StationId id) {
    final now = DateTime.fromMillisecondsSinceEpoch(g.lastSeenMs);
    final st = g.station(id);
    final up = g.withStation(
      id,
      st.copyWith(level: StationRules.level(g, id) + 1),
    );
    final a = Engine.stationRates(g, now), b = Engine.stationRates(up, now);
    return switch (id) {
      StationId.well =>
        '+${formatNumber(math.max(0, b.well - a.well))} moonlight/s',
      StationId.post =>
        '+${formatNumber(math.max(0, b.post - a.post))} dreams/s delivered',
      _ => '',
    };
  }

  List<Widget> _loom(
    BuildContext context,
    GameState g,
    GameController c,
    StationRates rates,
    int i,
  ) {
    final l = g.looms[i];
    final def = Engine.loomDef(g, i);
    if (!l.owned) {
      final cost = Engine.costFor(g, i, BuyMode.x1);
      final prev = i == 0 || g.looms[i - 1].owned;
      return [
        Text(
          prev
              ? 'An empty plot. Build a loom here to spin ${def.name.toLowerCase()}.'
              : 'Build the loom before this one first.',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 10),
        Center(
          child: BuyButton(
            key: const Key('card-build'),
            maxWidth: 220,
            label: 'Build',
            semanticLabel: 'Build the ${def.title}',
            cost: cost,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            lockedText: prev ? null : 'Build the last one first',
            onBuy: () => c.buyLoom(i, mode: BuyMode.x1),
          ),
        ),
      ];
    }
    final rate = rates.looms.length > i ? rates.looms[i] : 0.0;
    final upCost = Engine.loomUpgradeCost(g, i);
    final perSpin = Economy.basePerCycle(g, i);
    return [
      TakesMakes(
        takes: 'moonlight',
        makes:
            '${formatNumber(perSpin)} ${perSpin == 1 ? 'dream' : 'dreams'} a spin',
      ),
      NextLook(id: StationId.looms, level: l.level),
      _Stat(
        'Spins ${formatNumber(rate)} dreams/s',
        l.hasHelper
            ? '${def.helperName} spins it for you'
            : (l.running ? 'Spinning…' : 'Tap the loom to spin'),
        of: selected,
        resource: Resource.dreams,
      ),
      if (l.running && !l.hasHelper) SoftBar(value: l.progress.clamp(0, 1)),
      const SizedBox(height: 6),
      _bottleneck(g, rates, StationId.looms),
      _BuyRow(
        effect: _loomEffect(g, i),
        options: [
          for (final m in const [BuyMode.x1, BuyMode.x10, BuyMode.max])
            (
              m,
              Engine.levelsFor(g, i, m),
              Engine.costFor(g, i, m),
              Engine.canBuy(g, i, m) ? () => c.buyLoom(i, mode: m) : null,
            ),
        ],
        format: (v) => Economy.format(v, g),
        have: g.dreamlight,
        level: l.level,
      ),
      if (!l.hasHelper)
        _ActButton(
          label: l.running
              ? 'Spinning…'
              : g.well.stock <= 0
              ? 'Needs moonlight from the well'
              : 'Spin dreams',
          icon: Icons.autorenew_rounded,
          onPressed: l.running || g.well.stock <= 0 ? null : () => c.tapLoom(i),
        ),
      // The loom's helper.
      _Row(
        title: def.helperName,
        subtitle: l.hasHelper
            ? 'Spinning without taps, even while you sleep'
            : UnlockRules.isOpen(g, 'loom_helper')
            ? 'Spins this loom on their own'
            : 'Helpers open soon',
        trailing: l.hasHelper
            ? _levelUpCard(g, c, def.id)
            : GuideTarget(
                kind: 'hire',
                child: BuyButton(
                  key: const Key('card-hire'),
                  label: 'Hire',
                  semanticLabel: 'Hire ${def.helperName}',
                  cost: Economy.helperCostFor(g, i),
                  have: g.dreamlight,
                  format: (v) => Economy.format(v, g),
                  lockedText: UnlockRules.isOpen(g, 'loom_helper')
                      ? null
                      : 'Not yet',
                  onBuy: () => c.hireHelper(i),
                ),
              ),
      ),
      _skillRow(g, c, StationId.looms),
      if (upCost != null)
        _Row(
          title: '${def.title} boost ${'I' * (l.upgrades + 1)}',
          subtitle: 'Once a night: x2 ${def.name.toLowerCase()}',
          trailing: BuyButton(
            key: const Key('card-loom-upgrade'),
            label: 'Boost',
            semanticLabel: 'Boost the ${def.title}',
            cost: upCost,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            onBuy: () => c.buyLoomUpgrade(i),
          ),
        ),
    ];
  }

  String _loomEffect(GameState g, int i) {
    final next = Economy.nextMilestone(g.looms[i].level);
    final tier = g.looms[i].level;
    final storey = tier < 10
        ? 10
        : tier < 25
        ? 25
        : tier < 50
        ? 50
        : null;
    return [
      if (storey != null) 'New storey at Lv $storey',
      if (next != null) 'faster at Lv $next',
    ].join(' · ');
  }

  Widget _levelUpCard(GameState g, GameController c, String loomId) {
    final info = CardInfo(g, loomId);
    if (!info.canLevel) {
      return const Icon(Icons.check_circle_rounded, color: Palette.moonGold);
    }
    return PopButton(
      key: const Key('card-level-up'),
      color: Palette.aurora[1],
      onPressed: () => c.levelUpCard(loomId),
      child: Text(info.promote ? 'Promote' : 'Level up'),
    );
  }

  List<Widget> _post(
    BuildContext context,
    GameState g,
    GameController c,
    StationRates rates,
  ) {
    final p = g.post;
    if (!Pipeline.postOpen(g)) {
      final next = Engine.nextUnlock(g);
      return [
        Text(
          'The Dream Post opens soon. ${next?.def.id == 'post' ? next!.text : ''}',
          style: baloo(14, color: Palette.textDim),
        ),
      ];
    }
    final carrierCost = StationRules.carrierCost(g);
    final speedCost = StationRules.speedCost(g);
    return [
      TakesMakes(
        takes: '${formatNumber(Pipeline.roundLoad(g))} dreams a round',
        makes: 'dreamlight',
      ),
      NextLook(
        id: StationId.post,
        level: StationRules.level(g, StationId.post),
      ),
      _Stat(
        'Delivers ${formatNumber(rates.post)} dreams/s',
        'Porches ${formatNumber(g.porch)} waiting · ${Pipeline.carriers(g)} carriers',
        of: selected,
        resource: Resource.dreamlight,
      ),
      const SizedBox(height: 6),
      _bottleneck(g, rates, StationId.post),
      _StationUpgrade(id: StationId.post, effect: _effect(g, StationId.post)),
      if (!p.keeper)
        _ActButton(
          label: p.running
              ? 'Delivering…'
              : g.porch <= 0
              ? 'Spin dreams first'
              : 'Send a delivery',
          icon: Icons.mail_rounded,
          onPressed: p.running || g.porch <= 0 ? null : c.tapPost,
        ),
      _keeperRow(g, c, StationId.post),
      _skillRow(g, c, StationId.post),
      _Row(
        title: 'Hire a carrier',
        subtitle: 'Another walker on the lanes',
        trailing: BuyButton(
          key: const Key('card-carrier'),
          label: 'Hire',
          semanticLabel: 'Hire a carrier',
          cost: carrierCost,
          doneText: 'All hired',
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          onBuy: c.buyCarrier,
        ),
      ),
      _Row(
        title: 'Comfier slippers',
        subtitle: 'Carriers walk faster',
        trailing: BuyButton(
          key: const Key('card-speed'),
          label: 'Buy',
          semanticLabel: 'Buy comfier slippers',
          cost: speedCost,
          doneText: 'Fastest',
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          onBuy: c.buyCarrierSpeed,
        ),
      ),
    ];
  }

  // ------------------------------------------------------------ keepers

  Widget _keeperRow(GameState g, GameController c, StationId id) {
    final st = g.station(id);
    final name = Stations.keeperName[id] ?? 'Keeper';
    if (st.keeper) {
      final train = StationRules.trainCost(g, id);
      return _Row(
        title: '$name · Lv ${st.keeperLevel}',
        subtitle: 'Runs it for you, even while away',
        trailing: BuyButton(
          key: const Key('card-train'),
          label: 'Train',
          semanticLabel: 'Train the $name',
          cost: train,
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          onBuy: () => c.trainKeeper(id),
        ),
      );
    }
    final available = StationRules.keeperAvailable(g, id);
    final cost = StationRules.keeperCost(g, id);
    return _Row(
      title: name,
      subtitle: available
          ? 'Hire them to run it without taps'
          : 'Not hiring yet: ${Engine.nextUnlock(g)?.text ?? 'soon'}',
      trailing: GuideTarget(
        kind: 'hire',
        child: BuyButton(
          key: const Key('card-hire'),
          label: 'Hire',
          semanticLabel: 'Hire the $name',
          cost: cost ?? 0,
          have: g.dreamlight,
          format: (v) => Economy.format(v, g),
          lockedText: available && cost != null ? null : 'Not yet',
          onBuy: () => c.hireKeeper(id),
        ),
      ),
    );
  }

  Widget _skillRow(GameState g, GameController c, StationId id) {
    if (!StationRules.hasSkill(g, id)) return const SizedBox.shrink();
    return SkillButton(station: id);
  }

  // --------------------------------------------------------- the others

  List<Widget> _lantern(GameState g, GameController c) {
    final n = StationRules.lanterns(g);
    final max = StationRules.lanternMax(g);
    return [
      Align(
        alignment: Alignment.centerRight,
        child: AlbumButton(
          id: StationId.lantern,
          level: StationRules.level(g, StationId.lantern),
        ),
      ),
      _Stat(
        '$n of $max lanterns lit and ready',
        'A lantern doubles a station for ${Stations.lanternSeconds.round()} s',
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final id in flowStations)
            PopButton(
              key: Key('card-lantern-${id.name}'),
              color: const Color(0xFFFFC46B),
              semanticLabel: 'Light a lantern at ${_flowName(g, id)}',
              onPressed: n > 0 ? () => c.lightLantern(id) : null,
              child: Text(switch (id) {
                StationId.well => 'Well',
                StationId.looms => 'Looms',
                _ => 'Post',
              }),
            ),
        ],
      ),
      const SizedBox(height: 8),
      const _StationUpgrade(
        id: StationId.lantern,
        effect: '+1 lantern',
        modes: [BuyMode.x1],
      ),
    ];
  }

  List<Widget> _works(GameState g, GameController c, DateTime now) {
    final w = g.station(StationId.works);
    final ms = now.millisecondsSinceEpoch;
    final running = Pipeline.lineRunning(g, ms);
    String name(Machine m) => switch (m) {
      Machine.polisher => 'Polisher',
      Machine.bottler => 'Bottler',
      Machine.ribboner => 'Ribboner',
    };
    String what(Machine m) => switch (m) {
      Machine.polisher =>
        'x${Pipeline.polish(g).toStringAsFixed(2)} dream value',
      Machine.bottler => 'x${Pipeline.bottle(g).toStringAsFixed(2)} per round',
      Machine.ribboner => 'Ties helper cards as dreams pass',
    };
    return [
      Align(
        alignment: Alignment.centerRight,
        child: AlbumButton(
          id: StationId.works,
          level: BuildingAlbum.worksLevel(g),
        ),
      ),
      _Stat(
        w.keeper
            ? 'The Foreman keeps the line running'
            : running
            ? 'The line is running (${((w.runEndMs - ms) / 1000).ceil()} s)'
            : 'The line is idle: run it!',
        'Dreams ride the belt through every machine',
      ),
      if (!w.keeper)
        _ActButton(
          label: running ? 'Running…' : 'Run the line',
          icon: Icons.precision_manufacturing_rounded,
          onPressed: running ? null : c.runLine,
        ),
      for (final m in Machine.values)
        _Row(
          title: '${name(m)} · Lv ${w.track(m)}',
          subtitle: what(m),
          trailing: () {
            final cost = StationRules.machineCost(g, m);
            return BuyButton(
              key: Key('card-machine-${m.name}'),
              label: 'Upgrade',
              semanticLabel: 'Upgrade the ${name(m)}',
              cost: cost,
              have: g.dreamlight,
              format: (v) => Economy.format(v, g),
              onBuy: () => c.buyMachine(m),
            );
          }(),
        ),
      _keeperRow(g, c, StationId.works),
    ];
  }

  List<Widget> _townStation(GameState g, GameController c, StationId id) {
    final text = switch (id) {
      StationId.boulevard =>
        'Guide lost sleepwalkers home for tips. Parades bring prizes.',
      _ => '',
    };
    return [
      Text(text, style: baloo(14, color: Palette.textDim)),
      const SizedBox(height: 6),
      _keeperRow(g, c, id),
      _StationUpgrade(id: id, effect: 'Bigger tips', modes: const [BuyMode.x1]),
    ];
  }

  List<Widget> _market(GameState g, GameController c, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final featured = Pipeline.featured(g, ms);
    final period = Pipeline.pricePeriod(ms);
    final best = Pipeline.bestKind(g, ms);
    return [
      Text(
        'Prices drift. Feature the dream in demand.',
        style: baloo(14, color: Palette.textDim),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (var i = 0; i < g.looms.length; i++)
            if (g.looms[i].owned)
              ChoiceChip(
                key: Key('card-feature-$i'),
                selected: featured == i,
                onSelected: (_) => c.setFeatured(i),
                label: Text(
                  '${Engine.loomDef(g, i).name} '
                  'x${Pipeline.priceOf(g, i, period).toStringAsFixed(2)}'
                  '${i == best ? ' (best)' : ''}',
                  style: baloo(14, weight: 700),
                ),
              ),
        ],
      ),
      const SizedBox(height: 6),
      _keeperRow(g, c, StationId.market),
      const _StationUpgrade(
        id: StationId.market,
        effect: 'Better prices',
        modes: [BuyMode.x1],
      ),
    ];
  }

  List<Widget> _library(GameState g, GameController c, DateTime now) {
    final res = g.research;
    final list = StationRules.researchAvailable(g);
    final rush = StationRules.rushCost(g, now);
    return [
      if (res.running) ...[
        _Stat(
          'Researching ${Research.byId[res.activeId]?.name ?? ''}',
          '${formatDuration(Duration(milliseconds: math.max(0, res.endMs - now.millisecondsSinceEpoch)))} left',
        ),
        SoftBar(value: StationRules.researchProgress(g, now)),
        if (rush != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('card-rush'),
              onPressed: g.stars >= rush ? c.rushResearch : null,
              child: Text('Finish now: $rush stars'),
            ),
          ),
      ] else
        Text(
          'Choose what to study next. Research runs in real time.',
          style: baloo(14, color: Palette.textDim),
        ),
      for (final r in list.take(6))
        _Row(
          title: r.name,
          subtitle:
              '${r.description} · ${formatDuration(Duration(minutes: StationRules.researchMinutes(g, r).round()))}',
          trailing: BuyButton(
            key: Key('card-research-${r.id}'),
            label: 'Study',
            semanticLabel: 'Study ${r.name}',
            cost: r.cost,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            lockedText: res.running ? 'Studying' : null,
            onBuy: () => c.startResearch(r.id),
          ),
        ),
      _keeperRow(g, c, StationId.library),
      const _StationUpgrade(
        id: StationId.library,
        effect: 'Faster research',
        modes: [BuyMode.x1],
      ),
    ];
  }

  List<Widget> _edge(BuildContext context, WidgetRef ref, GameState g) {
    final c = ref.read(gameProvider.notifier);
    return [
      Text(
        'Mist creatures creep in from here. Chase them off for shards.',
        style: baloo(14, color: Palette.textDim),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          PopButton(
            key: const Key('card-watchtower'),
            color: Palette.aurora[1],
            maxWidth: 150,
            onPressed: () => openTownMinigame(context, ref, 'nightmare_run'),
            child: const Text('Watchtower'),
          ),
          PopButton(
            key: const Key('card-lab'),
            color: Palette.aurora[2],
            maxWidth: 150,
            onPressed: () => openTownMinigame(context, ref, 'bottle'),
            child: const Text('Nightmare Lab'),
          ),
          PopButton(
            key: const Key('card-nook'),
            color: Palette.aurora[0],
            maxWidth: 150,
            onPressed: () => openTownNook(context, ref),
            child: const Text('Companion Nook'),
          ),
        ],
      ),
      const SizedBox(height: 6),
      _keeperRow(g, c, StationId.edge),
      const _StationUpgrade(
        id: StationId.edge,
        effect: 'Wards last longer',
        modes: [BuyMode.x1],
      ),
    ];
  }

  List<Widget> _gate(GameState g, GameController c) {
    final can = Economy.canDawn(g);
    return [
      Text(
        can
            ? 'The runes glow. Greet the Dawn for ${Economy.dawnGain(g)} moonstones!'
            : 'The gate waits for the dawn. Keep weaving.',
        style: baloo(14),
      ),
      const SizedBox(height: 8),
      Center(
        child: PopButton(
          key: const Key('card-dawn'),
          maxWidth: 220,
          onPressed: () => c.setTab(HomeTabs.dawn),
          child: const Text('Open Dawn'),
        ),
      ),
    ];
  }
}

/// The boost a station card pointed at: the Upgrades tab puts it on top.
class BoostFocus extends Notifier<String?> {
  @override
  String? build() => null;
  void show(String key) => state = key;
  void clear() => state = null;
}

final boostFocusProvider = NotifierProvider<BoostFocus, String?>(
  BoostFocus.new,
);

/// "Show on map" from a list row (1.5): the home screen switches to the
/// Town and glides there.
class MapRequest extends Notifier<StationRef?> {
  @override
  StationRef? build() => null;
  void show(StationRef r) => state = r;
  void clear() => state = null;
}

final mapRequestProvider = NotifierProvider<MapRequest, StationRef?>(
  MapRequest.new,
);

/// The round button that shows [station] on the map.
class ShowOnMap extends ConsumerWidget {
  const ShowOnMap({super.key, required this.station});

  final StationRef station;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    key: Key('show-${station.spriteId}'),
    tooltip: 'Show on map',
    onPressed: () => ref.read(mapRequestProvider.notifier).show(station),
    icon: const Icon(Icons.map_rounded, color: Palette.moonGold),
  );
}

/// Bottom-bar tab indexes.
abstract final class HomeTabs {
  static const town = 0;
  static const upgrades = 1;
  static const keepers = 2;
  static const dawn = 3;
  static const shop = 4;
}

/// A keeper skill with its cooldown: ready, running, or recharging.
class SkillButton extends ConsumerWidget {
  const SkillButton({super.key, required this.station});

  final StationId station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final ms = now.millisecondsSinceEpoch;
    final st = g.station(station);
    final active = Pipeline.skillActive(g, station, ms);
    final ready = StationRules.canUseSkill(g, station, now);
    final left = StationRules.skillCooldownLeft(g, station, now);
    final total = Pipeline.skillCooldown(g, station) * 1000;
    final frac = total <= 0 ? 1.0 : 1 - left.inMilliseconds / total;
    final mult = Pipeline.skillMultiplier(g);
    return _Row(
      title: skillName(station),
      subtitle: active
          ? 'x${mult.toStringAsFixed(1)} for ${((st.skillEndMs - ms) / 1000).ceil()} s more!'
          : ready
          ? 'x${mult.toStringAsFixed(1)} for ${Pipeline.skillSeconds(g).round()} s'
          : 'Recharging: ${formatDuration(left)}',
      trailing: SizedBox(
        width: 88,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!ready)
              SizedBox.square(
                dimension: 44,
                child: CircularProgressIndicator(
                  key: const Key('skill-cooldown'),
                  value: frac.clamp(0.0, 1.0),
                  strokeWidth: 4,
                  color: Palette.aurora[0],
                  backgroundColor: Palette.cardHigh,
                ),
              ),
            if (ready)
              PopButton(
                key: const Key('card-skill'),
                minWidth: 84,
                color: Palette.aurora[0],
                semanticLabel: 'Use ${skillName(station)}',
                onPressed: () => c.useKeeperSkill(station),
                child: const Text('Use!'),
              )
            else
              Icon(
                active ? Icons.bolt_rounded : Icons.hourglass_bottom_rounded,
                color: active ? Palette.moonGold : Palette.textDim,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

/// x1 / x10 / Max level buttons for a station.
class _StationUpgrade extends ConsumerWidget {
  const _StationUpgrade({
    required this.id,
    required this.effect,
    this.modes = const [BuyMode.x1, BuyMode.x10, BuyMode.max],
  });

  final StationId id;
  final String effect;
  final List<BuyMode> modes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    if (StationRules.levelCost(g, id) == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Fully upgraded!',
          textAlign: TextAlign.center,
          style: baloo(14, weight: 700, color: Palette.moonGold),
        ),
      );
    }
    return _BuyRow(
      effect: effect,
      options: [
        for (final m in modes)
          () {
            final p = GameController.stationPlan(g, id, m);
            return (
              m,
              p.count,
              p.cost,
              p.count > 0 && p.cost <= g.dreamlight
                  ? () => c.upgradeStationBy(id, m)
                  : null,
            );
          }(),
      ],
      format: (v) => Economy.format(v, g),
      have: g.dreamlight,
      level: StationRules.level(g, id),
    );
  }
}

class _BuyRow extends StatelessWidget {
  const _BuyRow({
    required this.effect,
    required this.options,
    required this.format,
    required this.have,
    required this.level,
  });

  final String effect;

  /// (mode, levels it buys, price, what pressing does or null).
  final List<(BuyMode, int, double, VoidCallback?)> options;
  final String Function(double) format;
  final double have;
  final int level;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.upgrade_rounded,
                color: Palette.moonGold,
                size: 20,
              ),
              const SizedBox(width: 4),
              Text('Upgrade', style: baloo(15, weight: 800)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  effect,
                  key: const Key('card-effect'),
                  style: baloo(14, color: Palette.textDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (m, n, cost, onTap) in options) ...[
                if (m != options.first.$1) const SizedBox(width: 6),
                Expanded(
                  child: GuideTarget(
                    kind: m == options.first.$1 ? 'upgrade' : 'none',
                    child: BuyButton(
                      key: Key('card-up-${m.name}'),
                      minWidth: 0,
                      maxWidth: 400,
                      // Max names the level it reaches before you press.
                      label: m == BuyMode.max
                          ? (n > 0 && onTap != null
                                ? 'Max → Lv ${level + n}'
                                : 'Max')
                          : m.name,
                      semanticLabel: m == BuyMode.max
                          ? (n > 0
                                ? 'Upgrade to level ${level + n}'
                                : 'Upgrade as much as you can')
                          : 'Upgrade ${m.name}',
                      // With nothing affordable Max costs what x1 costs.
                      cost: n > 0 ? cost : options.first.$3,
                      have: have,
                      format: format,
                      onBuy: onTap,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.main, this.sub, {this.of, this.resource});
  final String main;
  final String sub;

  /// The station whose rate this is: a tap or a long press shows where
  /// the number comes from.
  final StationRef? of;
  final Resource? resource;

  @override
  Widget build(BuildContext context) {
    final r = of;
    if (r == null) return _text(false);
    void open() => BreakdownSheet.open(
      context,
      (g, now) => Breakdown.station(g, r, now),
      resource: resource,
    );
    return Semantics(
      container: true,
      button: true,
      hint: 'Shows where this number comes from',
      child: InkWell(
        key: const Key('card-stat'),
        borderRadius: BorderRadius.circular(10),
        onTap: open,
        onLongPress: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: _text(true),
        ),
      ),
    );
  }

  Widget _text(bool info) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                main,
                key: const Key('card-rate'),
                style: baloo(15, weight: 700).tabular,
              ),
            ),
            if (info) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: Palette.textDim,
              ),
            ],
          ],
        ),
        Text(sub, style: baloo(14, color: Palette.textDim)),
      ],
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.color,
    required this.icon,
    required this.text,
    this.action,
  });

  final Color color;
  final IconData icon;
  final String text;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.6)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: baloo(14, weight: 700, color: color)),
        ),
        if (action != null)
          TextButton(
            key: const Key('card-go'),
            onPressed: action!.$2,
            child: Text(action!.$1, style: baloo(14, weight: 800)),
          ),
      ],
    ),
  );
}

class _ActButton extends StatelessWidget {
  const _ActButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: FilledButton.icon(
      key: const Key('card-act'),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(
        label,
        style: baloo(
          15,
          weight: 800,
          color: onPressed == null ? Palette.text : Palette.skyTop,
        ),
      ),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: baloo(14, weight: 700)),
              Text(subtitle, style: baloo(14, color: Palette.textDim)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    ),
  );
}

/// Gives the station panel's card the guide's keys, so Luma can point at
/// its first upgrade and hire buttons. Only the card that is [current]
/// holds them (the outgoing card of a switch is still on screen).
class GuideScope extends InheritedWidget {
  const GuideScope({
    super.key,
    required this.upgradeKey,
    required this.hireKey,
    required this.changes,
    required this.current,
    required super.child,
  });

  final GlobalKey upgradeKey;
  final GlobalKey hireKey;

  /// Notifies when the open card changes.
  final Listenable changes;
  final bool Function() current;

  @override
  bool updateShouldNotify(GuideScope old) =>
      old.upgradeKey != upgradeKey || old.hireKey != hireKey;
}

/// Wraps [child] in the guide's key for [kind] ('upgrade' or 'hire')
/// when the card is the station panel's current one.
class GuideTarget extends StatelessWidget {
  const GuideTarget({super.key, required this.kind, required this.child});

  final String kind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<GuideScope>();
    if (s == null || (kind != 'hire' && kind != 'upgrade')) return child;
    return ListenableBuilder(
      listenable: s.changes,
      builder: (context, child) => s.current()
          ? KeyedSubtree(
              key: kind == 'hire' ? s.hireKey : s.upgradeKey,
              child: child!,
            )
          : KeyedSubtree(child: child!),
      child: child,
    );
  }
}

/// The card at peek size (1.4): one strip with the station's name and
/// level, its single Upgrade button with the price, a chevron to open
/// the whole card and a close button. The map stays free above it.
class PeekCard extends ConsumerWidget {
  const PeekCard({
    super.key,
    required this.selected,
    this.onGrow,
    this.onClose,
  });

  final StationRef selected;
  final VoidCallback? onGrow;
  final VoidCallback? onClose;

  /// The strip's height at normal text size.
  static const double height = 76;

  /// The strip's height with the (capped) text size.
  static double heightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.3)
        .scale(1);
    return height + 14 * (scale - 1);
  }

  /// The strip's one action: (label, price, onPressed, key), or null when
  /// the station has no simple upgrade (the Loomworks, the Gate).
  static (String, double, VoidCallback, String, String?)? action(
    GameState g,
    GameController c,
    StationRef r,
  ) {
    if (r.board) return null;
    if (r.station == StationId.looms) {
      final i = r.loom;
      final l = g.looms[i];
      final cost = Engine.costFor(g, i, BuyMode.x1);
      if (!l.owned) {
        final prev = i == 0 || g.looms[i - 1].owned;
        return (
          'Build',
          cost,
          () => c.buyLoom(i, mode: BuyMode.x1),
          'card-build',
          prev ? null : 'Not yet',
        );
      }
      return (
        'Upgrade',
        cost,
        () => c.buyLoom(i, mode: BuyMode.x1),
        'peek-up',
        null,
      );
    }
    final id = r.station;
    if (StationRules.levelCost(g, id) == null) return null;
    final p = GameController.stationPlan(g, id, BuyMode.x1);
    return (
      'Upgrade',
      p.cost,
      () => c.upgradeStationBy(id, BuyMode.x1),
      'peek-up',
      null,
    );
  }

  static String? _level(GameState g, StationRef r) {
    if (r.board) return null;
    return switch (r.station) {
      StationId.looms =>
        g.looms[r.loom].owned ? 'Lv ${g.looms[r.loom].level}' : null,
      StationId.works || StationId.gate => null,
      _ => 'Lv ${StationRules.level(g, r.station)}',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final r = selected;
    final act = action(g, c, r);
    final level = _level(g, r);
    // The strip keeps its height: big text is capped here (the full card
    // shows everything at any size).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        key: Key('card-peek-${r.spriteId}'),
        height: heightFor(context),
        child: Row(
          children: [
            const SizedBox(width: 4),
            IconButton(
              key: const Key('panel-full'),
              tooltip: 'Show the whole card',
              onPressed: onGrow,
              icon: const Icon(
                Icons.keyboard_arrow_up_rounded,
                color: Palette.textDim,
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stationName(g, r),
                    key: const Key('card-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: baloo(16, weight: 800),
                  ),
                  if (level != null)
                    Text(
                      level,
                      maxLines: 1,
                      style: baloo(14, weight: 700, color: Palette.moonGold),
                    ),
                ],
              ),
            ),
            if (act != null)
              GuideTarget(
                kind: act.$4 == 'peek-up' ? 'upgrade' : 'none',
                child: BuyButton(
                  key: Key(act.$4),
                  minWidth: 0,
                  maxWidth: 150,
                  label: act.$1,
                  cost: act.$2,
                  have: g.dreamlight,
                  format: (v) => Economy.format(v, g),
                  lockedText: act.$5,
                  onBuy: act.$3,
                ),
              ),
            IconButton(
              key: const Key('card-close'),
              tooltip: 'Close',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded, color: Palette.textDim),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// "Takes moonlight, makes 1 dream a spin" (1.4): what a station turns
/// into what, in one line on its card.
class TakesMakes extends StatelessWidget {
  const TakesMakes({super.key, required this.takes, required this.makes});

  final String takes;
  final String makes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Takes ',
            style: baloo(14, color: Palette.textDim),
          ),
          TextSpan(text: takes, style: baloo(14, weight: 700)),
          TextSpan(
            text: ', makes ',
            style: baloo(14, color: Palette.textDim),
          ),
          TextSpan(
            text: makes,
            style: baloo(14, weight: 700, color: Palette.moonGold),
          ),
        ],
      ),
      key: const Key('card-takes-makes'),
    ),
  );
}

/// "Next look at Lv 25 (4 to go), x2 dreams" with a small silhouette of
/// it (1.4 building tiers).
class NextLook extends StatelessWidget {
  const NextLook({super.key, required this.id, required this.level});

  final StationId id;
  final int level;

  /// The line's text (tests).
  static String text(StationId id, int level) {
    final next = Tiers.nextLevel(level);
    if (next == null) {
      return 'Final look: ${Tiers.name(id, Tiers.of(level))}';
    }
    final left = next - level;
    return 'Next look at Lv $next ($left to go), x2 ${Tiers.doubles[id]}';
  }

  @override
  Widget build(BuildContext context) {
    final next = Tiers.nextLevel(level);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          // The next look, as a dark shape: what the building grows into.
          Opacity(
            opacity: next == null ? 0.9 : 0.55,
            child: Icon(
              next == null ? Icons.star_rounded : Icons.house_siding_rounded,
              key: const Key('card-next-look-silhouette'),
              size: 22,
              color: next == null ? Palette.moonGold : const Color(0xFF0B0A24),
              shadows: const [Shadow(color: Color(0x88FFE7A3), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text(id, level),
              key: const Key('card-next-look'),
              style: baloo(14, weight: 700, color: Palette.text),
            ),
          ),
          AlbumButton(id: id, level: level),
        ],
      ),
    );
  }
}
