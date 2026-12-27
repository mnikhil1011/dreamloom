import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/moon.dart';
import '../../config/nights.dart';
import '../../core/clock.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/offer_strip.dart' show OfferText;
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'night_look.dart';

/// Tonight: the special night and its treats when there is one, the real
/// moon, and what the sky brings next.
class NightSheet extends ConsumerWidget {
  const NightSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const NightSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final run = NightRules.running(g, now);
    final phase = Moon.phase(now);
    final coming = Nights.coming(now).take(5).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(run?.def.name ?? 'The night sky'),
        Flexible(
          child: ListView(
            key: const Key('night-sheet'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              if (run != null) ...[
                _Tonight(run: run, g: g),
                const SizedBox(height: 14),
              ],
              TileCard(
                accent: Palette.sky,
                child: Row(
                  children: [
                    MoonDisc(phase: phase, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Txt(
                            Moon.name(phase),
                            key: const Key('moon-name'),
                            style: baloo(16, weight: 800),
                          ),
                          Txt(
                            'The real moon, out there tonight',
                            style: baloo(14, color: Palette.textDim),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const TileHeading('Coming up'),
              const SizedBox(height: 4),
              for (final r in coming) _Coming(run: r, now: now),
              if (g.nights.keepsakes.isNotEmpty) ...[
                const SizedBox(height: 14),
                const TileHeading('Your keepsakes'),
                const SizedBox(height: 6),
                _Keepsakes(ids: g.nights.keepsakes),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tonight extends ConsumerWidget {
  const _Tonight({required this.run, required this.g});

  final NightRun run;
  final GameState g;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final style = NightStyle.of(run.def.look);
    final treats = Nights.treats(run.def);
    final n = g.nights;
    final next = NightRules.next(g, now);
    final gift = next?.$1.gift ?? treats.last.gift;
    final twice = NightRules.canTwice(g, now);
    final shower = NightRules.canShower(g, now);
    return TileCard(
      accent: style.accent,
      lit: next?.$2 ?? false,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Txt(
            run.def.line,
            textAlign: TextAlign.center,
            style: baloo(16, weight: 700),
          ),
          Txt(
            tr('Ends in {0}', [formatLongDuration(run.end.difference(now))]),
            key: const Key('night-left'),
            style: baloo(14, color: Palette.textDim),
          ),
          const SizedBox(height: 12),
          _Steps(treats: treats, taken: n.taken, style: style),
          const SizedBox(height: 12),
          if (next != null || twice)
            for (final (icon, text) in _words(gift, g, now))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GameIcon(icon, size: 24),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Txt(
                        text,
                        style: baloo(17, weight: 800, color: Palette.moonGold),
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 8),
          if (next == null)
            Txt(
              twice
                  ? 'All treats are yours. This one can be had twice!'
                  : 'All treats are yours. Sweet dreams!',
              key: const Key('night-done'),
              textAlign: TextAlign.center,
              style: baloo(15, weight: 700),
            )
          else if (next.$2)
            PopButton(
              key: const Key('night-take'),
              minWidth: 180,
              maxWidth: 260,
              onPressed: c.takeNightTreat,
              child: const Txt('Open'),
            )
          else ...[
            SoftBar(
              value: n.caught / next.$1.at,
              height: 10,
              color: style.accent,
            ),
            const SizedBox(height: 6),
            Txt(
              tr('Catch {0} more {1} over the town', [
                next.$1.at - n.caught,
                next.$1.at - n.caught == 1
                    ? tr(run.def.light)
                    : tr(run.def.lights),
              ]),
              key: const Key('night-more'),
              textAlign: TextAlign.center,
              style: baloo(15, weight: 700),
            ),
          ],
          // Only there when it helps; saying no is leaving it alone.
          if (shower && !(next?.$2 ?? false)) ...[
            const SizedBox(height: 10),
            _AdButton(
              id: 'night-shower',
              free: g.removeAds,
              label: tr('{0} {1} at once', [Nights.shower, tr(run.def.lights)]),
              kind: AdPlacement.nightShower,
              onTap: () async {
                final sheet = Navigator.of(context);
                // The lights are over the town: the sheet makes room.
                if (await c.nightShower() && sheet.mounted) sheet.pop();
              },
            ),
          ],
          if (twice) ...[
            const SizedBox(height: 10),
            _AdButton(
              id: 'night-twice',
              free: g.removeAds,
              label: tr('The same again'),
              kind: AdPlacement.nightTreat,
              onTap: c.nightTwice,
            ),
          ],
        ],
      ),
    );
  }

  static List<(String, String)> _words(
    Map<String, double> gift,
    GameState g,
    DateTime now,
  ) => [
    for (final MapEntry(key: id, value: v) in gift.entries)
      ...switch (id) {
        'boost' => [
          ('cur_time', tr('2x everything for {0} minutes', [(v * 60).round()])),
        ],
        'stars' => OfferText.gift({'gems': v}, g, now),
        _ => OfferText.gift({id: v}, g, now),
      },
  ];
}

class _AdButton extends ConsumerStatefulWidget {
  const _AdButton({
    required this.id,
    required this.free,
    required this.label,
    required this.kind,
    required this.onTap,
  });

  final String id;
  final bool free;
  final String label;
  final AdPlacement kind;
  final Future<void> Function() onTap;

  @override
  ConsumerState<_AdButton> createState() => _AdButtonState();
}

class _AdButtonState extends ConsumerState<_AdButton> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).warmAd(widget.kind);
    });
  }

  @override
  Widget build(BuildContext context) => PopButton(
    key: Key(widget.id),
    minWidth: 220,
    maxWidth: 340,
    outline: true,
    onPressed: () => unawaited(widget.onTap()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.free) ...[
          const Icon(Icons.play_circle_fill_rounded, size: 20),
          const SizedBox(width: 6),
        ],
        Flexible(child: Txt(widget.label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

/// The way to the last treat, one dot each: taken, next, to come.
class _Steps extends StatelessWidget {
  const _Steps({
    required this.treats,
    required this.taken,
    required this.style,
  });

  final List<NightTreat> treats;
  final int taken;
  final NightStyle style;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final (i, t) in treats.indexed)
          Container(
            key: Key('night-step-$i'),
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < taken ? style.accent : const Color(0x33FFFFFF),
              border: Border.all(
                color: i == taken ? style.accent : const Color(0x40FFFFFF),
                width: i == taken ? 3 : 1,
              ),
            ),
            child: i < taken
                ? const Icon(
                    Icons.check_rounded,
                    size: 22,
                    color: Palette.skyTop,
                  )
                : t.at == 0
                ? const Icon(Icons.card_giftcard_rounded, size: 20)
                : Txt('${t.at}', style: baloo(15, weight: 800)),
          ),
      ],
    ),
  );
}

class _Coming extends StatelessWidget {
  const _Coming({required this.run, required this.now});

  final NightRun run;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final days = math.max(0, localDayIndex(run.start) - localDayIndex(now));
    return Padding(
      key: Key('coming-${run.id}'),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          switch (run.def.kind) {
            NightKind.fullMoon => const MoonDisc(phase: 0.5, size: 36),
            NightKind.newMoon => const MoonDisc(phase: 0, size: 36),
            NightKind.festival => NightGlyph(run.def.look, size: 36),
          },
          const SizedBox(width: 10),
          Expanded(child: Txt(run.def.name, style: baloo(16, weight: 700))),
          const SizedBox(width: 8),
          Txt(switch (days) {
            0 => 'Today',
            1 => 'Tomorrow',
            _ => tr('In {0} days', [days]),
          }, style: baloo(15, weight: 700, color: Palette.textDim)),
        ],
      ),
    );
  }
}

/// One shape for every kind of night played to the end, with how often.
class _Keepsakes extends StatelessWidget {
  const _Keepsakes({required this.ids});

  final Set<String> ids;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 8,
    children: [
      for (final d in Nights.all)
        if (ids.where((k) => k.startsWith('${d.id}_2')).length case final n
            when n > 0)
          Semantics(
            label: tr(d.name),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                d.kind == NightKind.fullMoon
                    ? const MoonDisc(phase: 0.5, size: 34)
                    : NightGlyph(d.look, size: 34),
                if (n > 1) Txt('x$n', style: baloo(15, weight: 800)),
              ],
            ),
          ),
    ],
  );
}
