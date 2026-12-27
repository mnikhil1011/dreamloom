import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'dunes_parts.dart';

/// Grain: this week's request, and the search for the Sandman.
class GrainSheet extends ConsumerWidget {
  const GrainSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final ask = DunesRules.ask(s);
    final need = Dunes.weekNeed(ask);
    final done = DunesRules.weekDone(s);
    final clues = DunesRules.clues(s);
    return IslandSheet(
      id: 'grain',
      title: 'Grain',
      help: 'sandman',
      children: [
        const Center(child: IslandPic('grain', height: 120)),
        const IslandHeading('This week’s request'),
        Txt(switch (ask) {
          WeekAsk.hand => tr('Send {0} caravans yourself', [need]),
          WeekAsk.mixed => tr('Sell {0} mixed loads', [need]),
          WeekAsk.contracts => tr('Finish {0} contracts', [need]),
        }, style: baloo(16, weight: 700)),
        const SizedBox(height: 4),
        SoftBar(value: s.weekHave / need, color: duneGold, height: 10),
        const SizedBox(height: 4),
        Txt(
          done && s.weekPaid
              ? tr('Thank you! A new one in {0}', [
                  formatDuration(DunesRules.weekLeft(s, c.now)),
                ])
              : tr('{0} of {1} · pays {2} gems, a crew card and glimmer sand', [
                  s.weekHave,
                  need,
                  Dunes.weekStars,
                ]),
          style: baloo(14, color: Palette.textDim),
        ),
        if (done && !s.weekPaid) ...[
          const SizedBox(height: 6),
          WideButton(
            key: const Key('week-claim'),
            color: Palette.moonGold,
            text: 'Claim the reward',
            onPressed: c.claimGrainWeek,
          ),
        ],
        if (s.awake)
          ..._awake(c, s.wishes, s.sand)
        else ...[
          IslandHeading(
            tr('Clues to the Sandman: {0} of {1}', [clues, Dunes.clues]),
          ),
          for (final o in Dunes.clueOases)
            _Clue(
              known: s.opened.contains(o),
              text: tr(Dunes.oases[o].clue!),
              where: tr(Dunes.oases[o].name),
              hint: tr('Not found yet · {0}', [
                tr(Dunes.ringNames[Dunes.oases[o].ring]),
              ]),
            ),
          for (final (i, l) in Dunes.letterClues.indexed)
            _Clue(
              known: DunesRules.letterClues(s) > i,
              text: tr(l),
              hint: tr('In a letter, for a weekly request'),
            ),
          const SizedBox(height: 8),
          if (DunesRules.dunesKnown(s)) ...[
            Txt(
              tr(
                'Every clue points to one hill: it breathes! Turn {0} saved '
                'minutes over him, and he will wake.',
                [Dunes.wakeMinutes],
              ),
              style: baloo(15, weight: 700),
            ),
            const SizedBox(height: 6),
            WideButton(
              key: const Key('sandman-wake'),
              color: Palette.moonGold,
              text: DunesRules.canWake(s)
                  ? 'Wake the Sandman'
                  : tr('{0} of {1} minutes saved', [
                      s.bank.floor(),
                      Dunes.wakeMinutes,
                    ]),
              onPressed: DunesRules.canWake(s)
                  ? () {
                      final nav = Navigator.of(context);
                      if (!c.wakeSandman()) return;
                      nav.pop();
                      unawaited(nav.push(WakeShow.route()));
                    }
                  : null,
            ),
            if (DunesRules.bankCap(s) < Dunes.wakeMinutes)
              Txt(
                'The glass is too small for that yet. Make it taller in the '
                'yard.',
                style: baloo(14, color: Palette.textDim),
              ),
          ],
        ],
      ],
    );
  }

  List<Widget> _awake(GameController c, int wishes, double sand) => [
    const IslandHeading('The Sandman'),
    const Center(child: IslandPic('sandman_awake', height: 150)),
    Txt(
      tr('He is awake! The town, the reef and the caravans earn {0} more.', [
        percent(Dunes.awakeBonus),
      ]),
      style: baloo(15, weight: 700),
    ),
    TileGrid(
      children: [
        UpgradeRow(
          icon: Icons.auto_awesome_rounded,
          accent: duneViolet,
          name: 'A wish',
          level: wishes,
          single: false,
          what: 'The town and the caravans earn a little more, for good.',
          now: '+${percent(Dunes.wishStep * wishes)}',
          next: '+${percent(Dunes.wishStep * (wishes + 1))}',
          buy: BuyButton(
            key: const Key('sandman-wish'),
            label: '',
            cost: Dunes.wishCost(wishes),
            have: sand,
            icon: 'cur_glimmer',
            color: duneViolet,
            format: formatNumber,
            semanticLabel: 'A wish',
            onBuy: c.wishSandman,
          ),
        ),
      ],
    ),
  ];
}

class _Clue extends StatelessWidget {
  const _Clue({
    required this.known,
    required this.text,
    required this.hint,
    this.where,
  });

  final bool known;
  final String text;
  final String hint;
  final String? where;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          known ? Icons.lightbulb_rounded : Icons.help_rounded,
          color: known ? Palette.moonGold : Palette.textDim,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Txt(
            known
                ? where == null
                      ? text
                      : '$where: “$text”'
                : hint,
            style: baloo(14, color: known ? Palette.text : Palette.textDim),
          ),
        ),
      ],
    ),
  );
}

/// The Sandman wakes: the end of the long search. Goes on by itself; a tap
/// moves it along.
class WakeShow extends StatefulWidget {
  const WakeShow({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => const WakeShow(),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  );

  @override
  State<WakeShow> createState() => WakeShowState();
}

class WakeShowState extends State<WakeShow> {
  int step = 0;
  Timer? _timer;

  static const _lines = [
    'The saved minutes run over the hill, all at once…',
    '“Mmmh… is it morning already?”',
    '“You found me! I only meant to rest my eyes.”',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2600), _next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    _timer?.cancel();
    if (!mounted || step >= _lines.length - 1) return;
    setState(() => step++);
    _timer = Timer(const Duration(milliseconds: 3000), _next);
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final size = MediaQuery.sizeOf(context);
    final last = step == _lines.length - 1;
    return Scaffold(
      key: const Key('wake-show'),
      backgroundColor: Palette.skyTop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.skyTop, Color(0xFF5C3F8E), Color(0xFF8A5570)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: still ? 0 : 900),
                        transitionBuilder: (child, a) => ScaleTransition(
                          scale: Tween(begin: 0.7, end: 1.0).animate(a),
                          child: FadeTransition(opacity: a, child: child),
                        ),
                        child: IslandPic(
                          step == 0 ? 'sandman_asleep' : 'sandman_awake',
                          key: ValueKey(step == 0),
                          height: size.height * (step == 0 ? 0.3 : 0.45),
                        ),
                      ),
                    ),
                  ),
                  // Large text on a small phone: the words shrink a little.
                  ShrinkToFit(maxFraction: 0.5, child: _words(last)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _words(bool last) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Txt(
        _lines[step],
        key: const Key('wake-line'),
        textAlign: TextAlign.center,
        style: baloo(20, weight: 800),
      ),
      const SizedBox(height: 12),
      if (last) ...[
        Txt(
          tr(
            '+{0} gems · the town, the reef and the caravans earn '
            '{1} more, for good',
            [Dunes.wakeStars, percent(Dunes.awakeBonus)],
          ),
          textAlign: TextAlign.center,
          style: baloo(16, weight: 700, color: Palette.windowGlow),
        ),
        const SizedBox(height: 12),
        PopButton(
          key: const Key('wake-ok'),
          maxWidth: 240,
          onPressed: () => Navigator.of(context).pop(),
          child: const Txt('Good morning!'),
        ),
      ] else
        Txt('Tap to go on', style: baloo(15, color: Palette.textDim)),
    ],
  );
}
