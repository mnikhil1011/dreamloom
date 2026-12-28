import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/flow_strip.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/homecoming.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart';
import '../home/calm.dart';
import '../home/go_to.dart';
import '../home/home_controller.dart';
import '../home/station_cards.dart';
import '../screens/missions_sheet.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

/// What a reward is, in words and pictures big enough to want.
class _RewardWords extends StatelessWidget {
  const _RewardWords(this.reward);

  final Reward reward;

  @override
  Widget build(BuildContext context) {
    Widget line(Widget icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Flexible(
            child: Txt(
              text,
              style: baloo(17, weight: 800, color: Palette.moonGold),
            ),
          ),
        ],
      ),
    );
    final r = reward;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (r.stars > 0)
          line(
            const GameIcon('cur_star', size: 24),
            tr('+{0} gems', [r.stars]),
          ),
        if (r.shards > 0)
          line(
            const GameIcon('cur_shard', size: 24),
            tr('+{0} moon shards', [r.shards]),
          ),
        if (r.cards > 0)
          line(
            Icon(
              Icons.style_rounded,
              size: 24,
              color: rarityColor(r.cardRarity),
            ),
            switch (r.cardRarity) {
              Rarity.common =>
                r.cards == 1
                    ? tr('+1 helper card')
                    : tr('+{0} helper cards', [r.cards]),
              _ => tr('{0} helper card', [rarityName(r.cardRarity)]),
            },
          ),
      ],
    );
  }
}

/// Luma at the door: a dream was kept while the player was away for days.
class HomecomingDialog extends ConsumerWidget {
  const HomecomingDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    return GameDialog(
      key: const Key('homecoming'),
      title: 'You’re home!',
      // Closing opens it too: a present is never lost.
      onClose: c.openHomecoming,
      centreActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LumaPortrait(size: 96, mood: LumaMood.happy),
          const SizedBox(height: 10),
          Txt(
            'We kept a dream for you.',
            textAlign: TextAlign.center,
            style: baloo(17, weight: 700),
          ),
          const SizedBox(height: 10),
          const _RewardWords(Homecoming.kept),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GameIcon('cur_time', size: 24),
                const SizedBox(width: 6),
                Flexible(
                  child: Txt(
                    tr('2x dreamlight for {0} minutes', [
                      (Homecoming.glowSeconds / 60).round(),
                    ]),
                    style: baloo(17, weight: 800, color: Palette.moonGold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        PopButton(
          key: const Key('homecoming-open'),
          minWidth: 180,
          onPressed: c.openHomecoming,
          child: const Txt('Open it'),
        ),
      ],
    );
  }
}

/// Over the town: the button of the way home, while there is something to
/// do on it today or the glow lasts.
class HomecomingLayer extends ConsumerWidget {
  const HomecomingLayer({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final g = m.game;
        if (g == null || m.welcomeBack != null || Calm.learning(g)) return null;
        final mission = HomecomingRules.mission(g) != null;
        final minutes = (g.homecoming.glow / 60).ceil();
        if (!mission && minutes == 0) return null;
        return (
          mission: mission,
          ready: HomecomingRules.ready(g),
          // In hundredths: the ring moves, the screen isn't rebuilt all day.
          part: mission
              ? (100 * HomecomingRules.have(g) / g.homecoming.target).floor()
              : 100,
          minutes: minutes,
          night: NightRules.running(g, c.now) != null,
        );
      }),
    );
    if (v == null) return const SizedBox.shrink();
    final pad = MediaQuery.paddingOf(context);
    final words = v.ready
        ? tr('Open!')
        : v.minutes > 0
        ? tr('2x {0}m', [v.minutes])
        : tr('Home');
    return ListenableBuilder(
      listenable: home,
      builder: (context, child) =>
          home.selected != null ? const SizedBox.shrink() : child!,
      child: Stack(
        children: [
          Positioned(
            left: 8 + pad.left,
            // Under the button of a special night.
            top: pad.top + FlowStrip.hud + 44 + (v.night ? 92 : 0),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Semantics(
                button: true,
                label: v.ready
                    ? tr('Welcome home: a reward is waiting')
                    : tr('Welcome home'),
                excludeSemantics: true,
                child: Bounce(
                  key: const Key('home-button'),
                  onTap: () => unawaited(HomecomingSheet.open(context)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Ring(part: v.part / 100, ready: v.ready),
                      const SizedBox(height: 2),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xE62F2468),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Txt(
                            words,
                            key: const Key('home-words'),
                            style: baloo(
                              14,
                              weight: 800,
                              color: Palette.moonGold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.part, required this.ready});

  final double part;
  final bool ready;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 56,
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xF02F2468),
              boxShadow: [
                BoxShadow(
                  color: Palette.moonGold.withValues(alpha: ready ? 0.7 : 0.3),
                  blurRadius: ready ? 16 : 8,
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: CircularProgressIndicator(
            value: ready ? 1 : part.clamp(0.0, 1.0),
            strokeWidth: 4,
            color: Palette.moonGold,
            backgroundColor: const Color(0x33FFFFFF),
          ),
        ),
        const Center(
          child: Icon(Icons.home_rounded, size: 32, color: Palette.moonGold),
        ),
      ],
    ),
  );
}

/// The five missions, one a day, and the choice at the end.
class HomecomingSheet extends ConsumerWidget {
  const HomecomingSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const HomecomingSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final h = g.homecoming;
    final minutes = (h.glow / 60).ceil();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Welcome home'),
        Flexible(
          child: ListView(
            key: const Key('home-sheet'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              if (minutes > 0) ...[
                TileCard(
                  accent: Palette.windowGlow,
                  lit: true,
                  child: Row(
                    children: [
                      const GameIcon('cur_dreamlight', size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Txt(
                          minutes == 1
                              ? tr('2x dreamlight for 1 more minute of play')
                              : tr(
                                  '2x dreamlight for {0} more minutes of play',
                                  [minutes],
                                ),
                          key: const Key('home-glow'),
                          style: baloo(16, weight: 800),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TileCard(
                lit: HomecomingRules.ready(g),
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _Days(taken: h.taken),
                    const SizedBox(height: 12),
                    ..._today(context, ref, g),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _today(BuildContext context, WidgetRef ref, GameState g) {
    final c = ref.read(gameProvider.notifier);
    final h = g.homecoming;
    Widget say(String text, String key) => Txt(
      text,
      key: Key(key),
      textAlign: TextAlign.center,
      style: baloo(17, weight: 700),
    );
    if (h.taken >= Homecoming.length) {
      return [say(tr('All done. It’s good to have you back!'), 'home-done')];
    }
    final d = HomecomingRules.mission(g);
    if (d == null) {
      return [
        say(tr('Well done! The next one comes tomorrow.'), 'home-tomorrow'),
        const SizedBox(height: 8),
        if (HomecomingRules.last(g))
          Txt(
            'Then you pick one of three rewards.',
            textAlign: TextAlign.center,
            style: baloo(15, color: Palette.textDim),
          )
        else
          _RewardWords(Homecoming.rewards[h.taken]),
      ];
    }
    final ready = HomecomingRules.ready(g);
    final last = HomecomingRules.last(g);
    String n(double v) => Economy.format(v, g);
    return [
      say(tr(d.text, [n(h.target)]), 'home-mission'),
      const SizedBox(height: 8),
      if (!ready) ...[
        SoftBar(
          value: HomecomingRules.have(g) / h.target,
          height: 10,
          color: Palette.moonGold,
        ),
        const SizedBox(height: 4),
        Txt(
          '${n(HomecomingRules.have(g))} / ${n(h.target)}',
          key: const Key('home-have'),
          style: baloo(15, weight: 700, color: Palette.textDim),
        ),
        const SizedBox(height: 8),
      ],
      if (last) ...[
        Txt(
          ready ? 'Pick your reward' : 'Then you pick one of these',
          style: baloo(15, weight: 700, color: Palette.textDim),
        ),
        const SizedBox(height: 6),
        for (final (i, r) in Homecoming.choice.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          if (ready)
            PopButton(
              key: Key('home-pick-$i'),
              outline: true,
              minWidth: 220,
              maxWidth: 340,
              onPressed: () => c.takeHomeMission(i),
              child: _RewardWords(r),
            )
          else
            _RewardWords(r),
        ],
      ] else
        _RewardWords(Homecoming.rewards[h.taken]),
      if (!last && ready) ...[
        const SizedBox(height: 10),
        PopButton(
          key: const Key('home-take'),
          minWidth: 180,
          maxWidth: 260,
          onPressed: c.takeHomeMission,
          child: const Txt('Collect'),
        ),
      ],
      if (!ready) ...[
        const SizedBox(height: 10),
        Semantics(
          button: true,
          label: tr('Go'),
          excludeSemantics: true,
          child: Bounce(
            key: const Key('home-go'),
            onTap: () => _go(context, ref, d.go),
            child: const SizedBox(
              height: 48,
              child: Center(widthFactor: 1, child: GoPill()),
            ),
          ),
        ),
      ],
    ];
  }

  /// Leads to where the mission is done; the sheet makes room.
  static void _go(BuildContext context, WidgetRef ref, HomeGo to) {
    if (to == HomeGo.board) {
      goToStation(ref, const StationRef.board());
      return;
    }
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    final c = ref.read(gameProvider.notifier)..travel(null);
    switch (to) {
      case HomeGo.upgrades:
        c.setTab(HomeTabs.upgrades);
      case HomeGo.missions:
        c.setTab(HomeTabs.town);
        unawaited(
          showGameSheet<void>(nav.context, (_) => const MissionsSheet()),
        );
      case HomeGo.town || HomeGo.board:
        c.setTab(HomeTabs.town);
    }
  }
}

/// Five days, one dot each: done, next, to come.
class _Days extends StatelessWidget {
  const _Days({required this.taken});

  final int taken;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var i = 0; i < Homecoming.length; i++)
          Container(
            key: Key('home-day-$i'),
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < taken ? Palette.moonGold : const Color(0x33FFFFFF),
              border: Border.all(
                color: i == taken ? Palette.moonGold : const Color(0x40FFFFFF),
                width: i == math.min(taken, Homecoming.length - 1) ? 3 : 1,
              ),
            ),
            child: i < taken
                ? const Icon(Icons.check_rounded, color: Palette.skyTop)
                : i == Homecoming.length - 1
                ? const Icon(
                    Icons.card_giftcard_rounded,
                    color: Palette.moonGold,
                  )
                : Txt('${i + 1}', style: baloo(17, weight: 800)),
          ),
      ],
    ),
  );
}
