import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/companions.dart';
import '../../config/moon_tree.dart';
import '../../config/sleepsea.dart';
import '../../config/dunes.dart';
import '../../config/stargarden.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/stargarden.dart';
import '../islands/dunes/dunes_sheets.dart';
import '../../game/model/game_state.dart';
import '../islands/garden/garden_sheets.dart';
import '../islands/sea/sea_finds.dart';
import '../widgets/common.dart';
import 'companion_float.dart';
import 'companion_info.dart';
import 'hatch_animation.dart';
import '../../ui/widgets/txt.dart';

/// Opens the Companion Nook.
Future<void> showCompanionNook(BuildContext context, WidgetRef ref) =>
    showGameSheet<void>(context, (_) => const CompanionNookSheet());

/// Opens one companion's page.
Future<void> showCompanionDetail(BuildContext context, String id) =>
    showGameSheet<void>(context, (_) => CompanionDetailSheet(id: id));

/// The Moon Tree node that opens the second active slot.
String get secondSlotNodeName {
  for (final n in MoonTree.nodes) {
    if (n.perk.effect == PerkEffect.companionSlots) return n.name;
  }
  return 'the Moon Tree';
}

/// Nightmare essence, short.
String formatEssence(double e) => e < 1000 ? '${e.floor()}' : formatNumber(e);

/// The Companion Nook: nightmare essence, the tamed nightmares sleeping
/// here (and waking them), the active slots, and all nine companions.
/// Companions are optional: the town works without them.
class CompanionNookSheet extends ConsumerStatefulWidget {
  const CompanionNookSheet({super.key});

  @override
  ConsumerState<CompanionNookSheet> createState() => _CompanionNookSheetState();
}

class _CompanionNookSheetState extends ConsumerState<CompanionNookSheet> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Wake-up countdowns.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _hatch() async {
    final c = ref.read(gameProvider.notifier);
    final before = {
      for (final e in c.game.companions.levels.entries)
        if (e.value > 0) e.key,
    };
    final r = c.hatch();
    if (r == null || !mounted) return;
    await showHatchReveal(context, r, ownedBefore: before);
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final comp = g.companions;
    final owned = Companions.all.where((d) => comp.owns(d.id)).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Companion Nook', help: 'companions'),
        Flexible(
          child: ListView(
            key: const Key('nook-list'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            children: [
              _NookHeader(game: g, now: c.now, onHatch: _hatch),
              const SizedBox(height: 12),
              _ActiveSlots(game: g),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Txt('Companions', style: baloo(17, weight: 800)),
                  Txt(
                    tr('{0} of {1} met', [owned, Companions.all.length]),
                    key: const Key('nook-count'),
                    style: baloo(14, color: Palette.textDim),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final fam in CompanionFamily.values) ...[
                _FamilyHeader(family: fam),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final d in Companions.all.where(
                      (d) => d.family == fam,
                    )) ...[
                      Expanded(
                        child: _CompanionTile(def: d, state: comp),
                      ),
                      if (d != Companions.all.lastWhere((x) => x.family == fam))
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
              ],
              // The Sleepsea's friends live there, and are listed here too.
              if (SeaRules.of(g).companions.isNotEmpty) ...[
                Txt('From the Sleepsea', style: baloo(17, weight: 800)),
                for (final c in Sleepsea.companions)
                  if (SeaRules.of(g).companions.containsKey(c.id))
                    SeaFriendTile(
                      def: c,
                      level: SeaRules.of(g).companions[c.id]!,
                    ),
                const SizedBox(height: 12),
              ],
              if (GardenRules.hasFriend(GardenRules.of(g))) ...[
                Txt('From the Stargarden', style: baloo(17, weight: 800)),
                for (var i = 0; i < Stargarden.friends.length; i++)
                  if (GardenRules.friendLevel(GardenRules.of(g), i) > 0)
                    GardenFriendTile(index: i, state: GardenRules.of(g)),
                const SizedBox(height: 12),
              ],
              if (DunesRules.hasFriend(DunesRules.of(g))) ...[
                Txt('From the Hourglass Dunes', style: baloo(17, weight: 800)),
                for (var i = 0; i < Dunes.friends.length; i++)
                  if (DunesRules.friendLevel(DunesRules.of(g), i) > 0)
                    DuneFriendTile(index: i, state: DunesRules.of(g)),
                const SizedBox(height: 12),
              ],
              Txt(
                'Companions are optional friends. Your town works just as '
                'well without them.',
                style: baloo(14, color: Palette.textDim),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NookHeader extends StatelessWidget {
  const _NookHeader({
    required this.game,
    required this.now,
    required this.onHatch,
  });
  final GameState game;
  final DateTime now;
  final VoidCallback onHatch;

  @override
  Widget build(BuildContext context) {
    final comp = game.companions;
    final ready = CompanionRules.ready(game, now);
    final ms = now.millisecondsSinceEpoch;
    final sorted = [...comp.nook]..sort();
    return GlowCard(
      glow: ready > 0 ? Palette.moonGold : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.blur_on_rounded,
                color: Color(0xFFB9A8FF),
                size: 22,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Semantics(
                  label: tr('{0} nightmare essence', [
                    formatEssence(comp.essence),
                  ]),
                  excludeSemantics: true,
                  child: Text.rich(
                    key: const Key('nook-essence'),
                    TextSpan(
                      children: [
                        TextSpan(
                          text: tr(formatEssence(comp.essence)),
                          style: baloo(20, weight: 800),
                        ),
                        TextSpan(
                          text: tr('  nightmare essence'),
                          style: baloo(14, color: Palette.textDim),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Txt(
            'Sleeping in the Nook',
            style: baloo(14, weight: 700, color: Palette.textDim),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            // The button moves below the beds when large text needs the room.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < Companions.nookSize; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _EggSlot(
                            wake: i < sorted.length ? sorted[i] : null,
                            nowMs: ms,
                          ),
                        ),
                    ],
                  ),
                ),
                FilledButton(
                  key: const Key('nook-hatch'),
                  onPressed: ready > 0 ? onHatch : null,
                  child: Txt(ready > 1 ? tr('Wake {0}', [ready]) : 'Wake'),
                ),
              ],
            ),
          ),
          if (comp.nook.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Txt(
                'Bottle the Nightmare at silver or gold to tame a nightmare. '
                'It sleeps a night here and wakes as a companion.',
                style: baloo(14, color: Palette.textDim),
              ),
            ),
        ],
      ),
    );
  }
}

class _EggSlot extends StatelessWidget {
  const _EggSlot({required this.wake, required this.nowMs});
  final int? wake;
  final int nowMs;

  @override
  Widget build(BuildContext context) {
    final w = wake;
    final ready = w != null && w <= nowMs;
    final label = w == null
        ? 'Empty'
        : ready
        ? 'Ready!'
        : formatDuration(Duration(milliseconds: w - nowMs));
    return Semantics(
      label: trn(
        trn(w == null ? 'Empty bed' : tr('Tamed nightmare, {0}', [label])),
      ),
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            width: 44,
            height: 48,
            child: Center(
              child: w == null
                  ? Container(
                      width: 34,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0x33F4F1FF)),
                      ),
                    )
                  : EggIcon(size: 42, ready: ready),
            ),
          ),
          Txt(
            label,
            style: baloo(
              11.5,
              weight: 700,
              color: ready ? Palette.moonGold : Palette.textDim,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveSlots extends StatelessWidget {
  const _ActiveSlots({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    final slots = CompanionRules.slots(game);
    final active = game.companions.active;
    Widget slot(int i) {
      final locked = i >= slots;
      final id = i < active.length ? active[i] : null;
      final def = id == null ? null : Companions.byId[id];
      final label = locked
          ? tr('Slot {0} locked. {1} on the Moon Tree opens it', [
              i + 1,
              secondSlotNodeName,
            ])
          : def == null
          ? tr('Slot {0}, empty', [i + 1])
          : tr('Slot {0}, {1}', [i + 1, def.name]);
      return Expanded(
        child: Semantics(
          container: true,
          label: trn(label),
          button: def != null,
          excludeSemantics: true,
          child: InkWell(
            key: Key('nook-slot-${i + 1}'),
            borderRadius: BorderRadius.circular(16),
            onTap: def == null
                ? null
                : () => showCompanionDetail(context, def.id),
            child: GlowCard(
              color: locked ? Palette.locked : Palette.cardHigh,
              glow: def == null ? null : familyColor(def.family),
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 44,
                    child: locked
                        ? const Icon(Icons.lock_rounded, color: Palette.textDim)
                        : def == null
                        ? const Icon(
                            Icons.add_circle_outline_rounded,
                            color: Palette.textDim,
                          )
                        : CompanionPortrait(id: def.id, size: 44),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Txt(
                          tr('Slot {0}', [i + 1]),
                          style: baloo(14, color: Palette.textDim),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Txt(
                            locked
                                ? 'Moon Tree'
                                : def == null
                                ? 'Empty'
                                : def.name,
                            maxLines: 1,
                            style: baloo(14, weight: 700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [slot(0), const SizedBox(width: 8), slot(1)]);
  }
}

class _FamilyHeader extends StatelessWidget {
  const _FamilyHeader({required this.family});
  final CompanionFamily family;

  @override
  Widget build(BuildContext context) {
    final blurb = switch (family) {
      CompanionFamily.pet => 'cosy, and boost dreams',
      CompanionFamily.ghost => 'shy, and boost nightmare work',
      CompanionFamily.guardian => 'rare, and boost the whole town',
    };
    return Row(
      children: [
        Icon(familyIcon(family), size: 16, color: familyColor(family)),
        const SizedBox(width: 5),
        Txt(switch (family) {
          CompanionFamily.pet => 'Dream pets',
          CompanionFamily.ghost => 'Friendly ghosts',
          CompanionFamily.guardian => 'Guardians',
        }, style: baloo(14, weight: 800, color: familyColor(family))),
        const SizedBox(width: 6),
        Expanded(
          child: Txt(blurb, style: baloo(14, color: Palette.textDim)),
        ),
      ],
    );
  }
}

class _CompanionTile extends StatelessWidget {
  const _CompanionTile({required this.def, required this.state});
  final CompanionDef def;
  final CompanionsState state;

  @override
  Widget build(BuildContext context) {
    final level = state.levelOf(def.id);
    final owned = level > 0;
    final slot = state.active.indexOf(def.id);
    final color = familyColor(def.family);
    return Semantics(
      button: true,
      label: trn(
        trn(
          owned
              ? tr('{0}, {1}, level {2}{3}', [
                  def.name,
                  familyName(def.family),
                  level,
                  slot >= 0 ? tr(', active in slot {0}', [slot + 1]) : '',
                ])
              : tr('Unknown {0}, not met yet', [
                  familyName(def.family).toLowerCase(),
                ]),
        ),
      ),
      excludeSemantics: true,
      child: InkWell(
        key: Key('companion-${def.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => showCompanionDetail(context, def.id),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          decoration: BoxDecoration(
            color: owned ? Palette.cardHigh : Palette.locked,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: owned ? 0.9 : 0.3),
              width: owned ? 2 : 1.2,
            ),
            boxShadow: [
              if (slot >= 0)
                BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 12),
            ],
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: owned ? 0.35 : 0.12),
                          color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: CompanionPortrait(
                      id: def.id,
                      size: 74,
                      silhouette: !owned,
                    ),
                  ),
                  if (!owned)
                    Positioned.fill(
                      child: Center(
                        child: Txt(
                          '?',
                          style: baloo(
                            28,
                            weight: 800,
                            color: color.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  if (slot >= 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Txt(
                          '${slot + 1}',
                          style: baloo(14, weight: 800, color: Palette.skyTop),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Txt(
                  owned ? def.name : '???',
                  maxLines: 1,
                  style: baloo(14, weight: 700),
                ),
              ),
              _LevelPips(level: level, color: color, size: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelPips extends StatelessWidget {
  const _LevelPips({required this.level, required this.color, this.size = 8});
  final int level;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < Companions.maxLevel; i++)
        Container(
          width: size,
          height: size,
          margin: EdgeInsets.all(size * 0.25),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < level ? color : const Color(0x26F4F1FF),
          ),
        ),
    ],
  );
}

/// One companion: floating, its family, a funny line, what it does now
/// and at the next level, feeding, and choosing its slot.
class CompanionDetailSheet extends ConsumerWidget {
  const CompanionDetailSheet({
    super.key,
    required this.id,
    this.animate = true,
  });

  final String id;

  /// False keeps the float still (screenshots).
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final def = Companions.byId[id]!;
    final comp = g.companions;
    final level = comp.levelOf(id);
    final owned = level > 0;
    final color = familyColor(def.family);
    final slots = CompanionRules.slots(g);
    final slot = comp.active.indexOf(id);
    final cost = CompanionRules.feedCost(g, id);
    final canFeed =
        cost != null &&
        cost.dreamlight <= g.dreamlight &&
        cost.essence <= comp.essence;

    Widget slotButton(int i) {
      final locked = i >= slots;
      final here = slot == i;
      final label = here ? tr('In slot {0}', [i + 1]) : tr('Slot {0}', [i + 1]);
      return Expanded(
        child: Tooltip(
          message: trn(
            trn(
              locked
                  ? tr('{0} on the Moon Tree opens a second slot', [
                      secondSlotNodeName,
                    ])
                  : tr('Walk with you in slot {0}', [i + 1]),
            ),
          ),
          child: OutlinedButton.icon(
            key: Key('companion-slot-${i + 1}'),
            onPressed: !owned || locked || here
                ? null
                : () {
                    final before = List.of(comp.active);
                    c.setActiveCompanion(id, slot: i);
                    // Only a swap can be undone; a free slot loses nothing.
                    if (before.length > i) {
                      ref.read(_swapUndoProvider.notifier).offer(before);
                    }
                  },
            icon: Icon(
              locked
                  ? Icons.lock_rounded
                  : here
                  ? Icons.check_circle_rounded
                  : Icons.favorite_border_rounded,
              size: 18,
            ),
            label: Txt(locked ? 'Slot 2 locked' : label),
            style: OutlinedButton.styleFrom(
              foregroundColor: here ? color : Palette.text,
              disabledForegroundColor: here ? color : Palette.textDim,
              minimumSize: const Size(48, 46),
              side: BorderSide(
                color: here ? color : const Color(0x44F4F1FF),
                width: here ? 2 : 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      );
    }

    final now = companionEffects(id, owned ? level : 1);
    final next = owned && level < Companions.maxLevel
        ? companionEffects(id, level + 1)
        : const <String>[];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(owned ? def.name : 'Not met yet'),
        Flexible(
          child: ListView(
            key: const Key('companion-detail'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            children: [
              Center(
                child: owned
                    ? CompanionFloat(id: id, size: 190, animate: animate)
                    : SizedBox.square(
                        dimension: 170,
                        child: Center(
                          child: CompanionPortrait(
                            id: id,
                            size: 140,
                            silhouette: true,
                          ),
                        ),
                      ),
              ),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(familyIcon(def.family), size: 15, color: color),
                      const SizedBox(width: 4),
                      Txt(
                        familyName(def.family),
                        key: const Key('companion-family'),
                        style: baloo(14, weight: 800, color: color),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Txt(
                owned
                    ? companionFlavour[id] ?? ''
                    : tr('A tamed nightmare might wake as this {0}.', [
                        familyName(def.family).toLowerCase(),
                      ]),
                textAlign: TextAlign.center,
                style: baloo(
                  15,
                  color: Palette.textDim,
                ).copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),
              GlowCard(
                color: Palette.cardHigh,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Txt(
                          owned
                              ? tr('Level {0} of {1}', [
                                  level,
                                  Companions.maxLevel,
                                ])
                              : 'At level 1',
                          key: const Key('companion-level'),
                          style: baloo(15, weight: 800),
                        ),
                        const Spacer(),
                        _LevelPips(level: level, color: color),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final e in now)
                      _Effect(text: e, color: color, key: Key('effect-$e')),
                    if (next.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Txt(
                        tr('At level {0}: {1}', [level + 1, next.join(', ')]),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                    if (owned && slot < 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Txt(
                          'Only active companions help.',
                          style: baloo(14, color: Palette.textDim),
                        ),
                      ),
                  ],
                ),
              ),
              if (owned) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('companion-feed'),
                        onPressed: canFeed ? () => c.feedCompanion(id) : null,
                        icon: const Icon(Icons.cookie_rounded, size: 18),
                        label: Txt(
                          cost == null
                              ? 'Fully grown'
                              : tr('Feed  {0}', [_costText(cost)]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cost != null && !canFeed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Txt(
                      def.family == CompanionFamily.pet
                          ? 'Pets eat dreamlight.'
                          : def.family == CompanionFamily.ghost
                          ? 'Ghosts eat nightmare essence, from the Edge '
                                'minigames.'
                          : 'Guardians eat dreamlight and nightmare essence.',
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ),
                const SizedBox(height: 10),
                Txt(
                  'Walk with you',
                  style: baloo(14, weight: 700, color: Palette.textDim),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    slotButton(0),
                    const SizedBox(width: 8),
                    slotButton(1),
                  ],
                ),
                if (slots < 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Txt(
                      tr('{0} on the Moon Tree opens slot 2.', [
                        secondSlotNodeName,
                      ]),
                      key: const Key('companion-slot2-hint'),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ),
                const _SwapUndoBar(),
              ] else ...[
                const SizedBox(height: 12),
                Txt(
                  'Tamed nightmares from Bottle the Nightmare sleep a night '
                  'in the Nook and wake as dream pets, friendly ghosts or, '
                  'rarely, guardians.',
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _costText(({double dreamlight, double essence}) cost) => [
    if (cost.dreamlight > 0) tr('{0} light', [formatNumber(cost.dreamlight)]),
    if (cost.essence > 0) tr('{0} essence', [formatEssence(cost.essence)]),
  ].join(' + ');
}

class _Effect extends StatelessWidget {
  const _Effect({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Row(
      children: [
        Icon(Icons.trending_up_rounded, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(child: Txt(text, style: baloo(15, weight: 700))),
      ],
    ),
  );
}

/// Who walked with you before the last swap, for five seconds.
class _SwapUndo extends Notifier<List<String>?> {
  Timer? _t;

  @override
  List<String>? build() {
    ref.onDispose(() => _t?.cancel());
    return null;
  }

  void offer(List<String> before) {
    _t?.cancel();
    state = before;
    _t = Timer(const Duration(seconds: 5), () => state = null);
  }

  void undo() {
    final before = state;
    _t?.cancel();
    state = null;
    if (before != null) {
      ref.read(gameProvider.notifier).restoreActiveCompanions(before);
    }
  }
}

final _swapUndoProvider =
    NotifierProvider.autoDispose<_SwapUndo, List<String>?>(_SwapUndo.new);

class _SwapUndoBar extends ConsumerWidget {
  const _SwapUndoBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final before = ref.watch(_swapUndoProvider);
    if (before == null) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(child: Txt('Swapped.', style: baloo(14))),
        TextButton(
          key: const Key('companion-undo'),
          onPressed: ref.read(_swapUndoProvider.notifier).undo,
          child: const Txt('Undo'),
        ),
      ],
    );
  }
}
