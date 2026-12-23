import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import 'dunes_parts.dart';

/// A route being planned: up to two stops, and what rides along.
@immutable
class RouteDraft {
  const RouteDraft({this.a, this.b, this.extra = Extra.none});

  final int? a;
  final int? b;
  final Extra extra;

  bool get isEmpty => a == null && b == null;
  bool get full => a != null && b != null;
  bool has(int o) => a == o || b == o;

  /// Tapping a stop puts it in, or takes it out; a third one takes the
  /// place of the second.
  RouteDraft tap(int o) => o == a
      ? RouteDraft(a: b, extra: extra)
      : o == b
      ? RouteDraft(a: a, extra: extra)
      : a == null
      ? RouteDraft(a: o, extra: extra)
      : RouteDraft(a: a, b: o, extra: extra);

  RouteDraft withExtra(Extra e) => RouteDraft(a: a, b: b, extra: e);
}

/// The bar under the map while a route is planned: the stops, what the
/// trip would bring, what may ride along, and Send.
class RoutePlanner extends ConsumerWidget {
  const RoutePlanner({
    super.key,
    required this.draft,
    required this.onChange,
    required this.onOasis,
    required this.onDone,
  });

  final RouteDraft draft;
  final ValueChanged<RouteDraft> onChange;
  final ValueChanged<int> onOasis;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final now = c.now;
    final pearl = DunesRules.finestPearl(g);
    final free = DunesRules.freeCaravan(s);
    // What rode along may be gone since.
    final extra = DunesRules.hasExtra(g, draft.extra, now, pearl ?? 0)
        ? draft.extra
        : Extra.none;
    final plan = draft.full
        ? DunesRules.plan(
            g,
            draft.a!,
            draft.b!,
            now,
            caravan: free,
            extra: extra,
            grade: pearl ?? 0,
          )
        : null;
    final sleepy = [
      for (final o in s.opened)
        if (Dunes.oases[o].good == Good.sleep) o,
    ].isNotEmpty;
    return Container(
      key: const Key('planner'),
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xF2221E52),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: duneGold.withValues(alpha: 0.6)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Stop(oasis: draft.a, onTap: onOasis),
              ),
              const Icon(Icons.arrow_forward_rounded, color: duneGold),
              const SizedBox(width: 4),
              Expanded(
                child: _Stop(oasis: draft.b, onTap: onOasis),
              ),
              IconButton(
                key: const Key('plan-close'),
                tooltip: tr('Close'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onDone,
                icon: const Icon(Icons.close_rounded, color: Palette.text),
              ),
            ],
          ),
          Txt(
            plan == null
                ? 'Tap two oases on the map'
                : tr('{0} in {1}', [
                    loadWords(plan.load),
                    formatDuration(plan.duration),
                  ]),
            key: const Key('plan-words'),
            style: baloo(16, weight: 800, height: 1.15).tabular,
          ),
          if (plan != null)
            Txt(
              [
                plan.mixed
                    ? tr('Two goods: +{0}', [percent(Dunes.mixedBonus)])
                    : tr('One good only: no bonus'),
                if (plan.stormy) tr('A storm: a long detour'),
              ].join(' · '),
              style: baloo(
                14,
                weight: 700,
                height: 1.2,
                color: plan.stormy
                    ? const Color(0xFFFFB08A)
                    : plan.mixed
                    ? const Color(0xFF9FE8B8)
                    : Palette.textDim,
              ),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            children: [
              if (DunesRules.hasExtra(g, Extra.dreams, now))
                _extra(
                  Extra.dreams,
                  extra,
                  tr('Dreams +{0}', [percent(Dunes.extraBonus(Extra.dreams))]),
                ),
              if (pearl != null)
                _extra(
                  Extra.pearl,
                  extra,
                  tr('{0} +{1}', [
                    tr(Sleepsea.pearls[pearl].name),
                    percent(Dunes.extraBonus(Extra.pearl, pearl)),
                  ]),
                ),
              if (DunesRules.hasExtra(g, Extra.fruit, now))
                _extra(
                  Extra.fruit,
                  extra,
                  tr('{0} starfruit +{1}', [
                    Dunes.fruitLoad,
                    percent(Dunes.extraBonus(Extra.fruit)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: PopButton(
                  key: const Key('plan-best'),
                  minWidth: 0,
                  maxWidth: double.infinity,
                  color: duneViolet,
                  onPressed: () {
                    final r = DunesRules.bestRoute(g, now);
                    if (r != null) {
                      onChange(RouteDraft(a: r.$1, b: r.$2, extra: extra));
                    }
                  },
                  child: const Txt('Best sale'),
                ),
              ),
              if (sleepy) ...[
                const SizedBox(width: 6),
                Expanded(
                  child: PopButton(
                    key: const Key('plan-best-sleep'),
                    minWidth: 0,
                    maxWidth: double.infinity,
                    color: duneViolet,
                    onPressed: () {
                      final r = DunesRules.bestRoute(g, now, sleep: true);
                      if (r != null) {
                        onChange(RouteDraft(a: r.$1, b: r.$2, extra: extra));
                      }
                    },
                    child: const Txt('Sleep sand'),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                child: PopButton(
                  key: const Key('plan-send'),
                  minWidth: 0,
                  maxWidth: double.infinity,
                  onPressed: plan == null || free == null
                      ? null
                      : () {
                          if (c.sendCaravan(
                            draft.a!,
                            draft.b!,
                            extra: extra,
                            grade: pearl ?? 0,
                          )) {
                            onDone();
                          }
                        },
                  child: Txt(free == null ? 'All away' : 'Send'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _extra(Extra e, Extra now, String label) => ChoiceChip(
    key: Key('extra-${e.name}'),
    label: Txt(label, style: baloo(14, weight: 700)),
    selected: now == e,
    onSelected: (on) => onChange(draft.withExtra(on ? e : Extra.none)),
  );
}

class _Stop extends StatelessWidget {
  const _Stop({required this.oasis, required this.onTap});

  final int? oasis;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final o = oasis;
    if (o == null) {
      return Txt('…', style: baloo(16, weight: 800, color: Palette.textDim));
    }
    final def = Dunes.oases[o];
    return InkWell(
      key: Key('stop-$o'),
      onTap: () => onTap(o),
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            IslandPic(goodPic(def.good), height: 26),
            const SizedBox(width: 6),
            Expanded(
              child: Txt(def.name, style: baloo(14, weight: 700, height: 1.05)),
            ),
          ],
        ),
      ),
    );
  }
}
