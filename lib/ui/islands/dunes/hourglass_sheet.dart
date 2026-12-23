import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../config/islands.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'dunes_parts.dart';

/// The Great Hourglass: the time saved, and where to let it run.
class HourglassSheet extends ConsumerStatefulWidget {
  const HourglassSheet({super.key});

  @override
  ConsumerState<HourglassSheet> createState() => _HourglassSheetState();
}

class _HourglassSheetState extends ConsumerState<HourglassSheet> {
  int _turns = 0;

  static String _what(IslandId? id) => switch (id) {
    null => 'The town earns all of it at once.',
    IslandId.sleepsea => 'The reef glows on, and divers come home sooner.',
    IslandId.stargarden => 'Stars grow, crosses ripen, Ondo flies ahead.',
    IslandId.dunes => 'Caravans come home, and oases fill up again.',
  };

  static String _name(IslandId? id) =>
      id == null ? 'Dream town' : Islands.of(id).name;

  void _flip(IslandId? place) {
    final r = ref.read(gameProvider.notifier).flipGlass(place);
    if (r == null) return;
    setState(() => _turns++);
    unawaited(
      showGameDialog<void>(
        context,
        (_) => GameDialog(
          key: const Key('flip-dialog'),
          title: tr('{0} minutes, all at once', [r.minutes]),
          centreActions: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IslandPic(IslandPic.mapName(place), height: 150),
              const SizedBox(height: 6),
              Txt(
                place == null
                    ? tr('The town earned {0} dreamlight.', [
                        formatNumber(r.dreamlight),
                      ])
                    : tr('{0}: {1}', [tr(_name(place)), tr(_what(place))]),
                textAlign: TextAlign.center,
                style: baloo(16, weight: 700),
              ),
            ],
          ),
          actions: [
            PopButton(
              key: const Key('flip-ok'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Txt('Lovely!'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final cap = DunesRules.bankCap(s);
    final can = DunesRules.canFlip(g);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return IslandSheet(
      id: 'glass',
      title: 'The Great Hourglass',
      help: 'hourglass',
      children: [
        Center(
          child: AnimatedRotation(
            turns: _turns.toDouble(),
            duration: Duration(milliseconds: still ? 0 : 900),
            curve: Curves.easeInOutBack,
            child: IslandPic(
              'great_glass_${(s.bank / math.max(1, cap) * 4).floor().clamp(0, 4)}',
              height: 170,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Txt(
          tr('{0} of {1} minutes saved', [s.bank.floor(), cap]),
          key: const Key('glass-words'),
          textAlign: TextAlign.center,
          style: baloo(18, weight: 800, color: Palette.moonGold).tabular,
        ),
        SoftBar(value: s.bank / math.max(1, cap), color: duneGold, height: 10),
        const SizedBox(height: 4),
        Txt(
          can
              ? 'It fills while you play, anywhere. Where shall it run?'
              : tr(
                  'It fills while you play, anywhere. Turn it from {0} '
                  'minutes on.',
                  [Dunes.flipMin],
                ),
          style: baloo(14, color: Palette.textDim),
        ),
        for (final id in [null, ...IslandId.values])
          if (id == null || g.islands.visited.contains(id))
            DuneRow(
              picture: IslandPic.mapName(id),
              title: _name(id),
              lines: [_what(id)],
              trailing: PopButton(
                key: Key('flip-${id?.name ?? 'town'}'),
                minWidth: 72,
                color: duneGold,
                semanticLabel: tr('Turn it for {0}', [tr(_name(id))]),
                onPressed: can ? () => _flip(id) : null,
                child: const Txt('Turn'),
              ),
            ),
      ],
    );
  }
}
