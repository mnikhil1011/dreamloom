import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../screens/dialogs.dart';
import '../../config/balance.dart';
import '../../config/minigames.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../widgets/offer_strip.dart';
import '../widgets/play_odds.dart';
import '../../game/model/game_state.dart';
import '../build/build_sheet.dart';
import '../guide/luma_bubble.dart';
import '../guide/luma_lessons.dart' show LumaMood;
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import 'bottle_screen.dart';
import 'minigame_play.dart';
import 'minigame_session.dart';
import 'nightmare_run_screen.dart';
import '../../ui/widgets/txt.dart';

/// Opens the Minigames sheet. With [focus], that game is listed first
/// with its "how to play" open (e.g. when its building is tapped).
Future<void> showMinigamesSheet(
  BuildContext context,
  WidgetRef ref, {
  MinigameKind? focus,
}) => showGameSheet<void>(context, (_) => MinigamesSheet(focus: focus));

/// Luma's "how to play" for each game.
const Map<MinigameKind, String> minigameHowTo = {
  MinigameKind.nightmareRun:
      'Drag left and right to glide past the storm puffs, and scoop up the '
      'golden dream motes. Five motes in a row raise your multiplier! '
      'Three hearts, about fifty seconds, and it speeds up as you go.',
  MinigameKind.bottle:
      'Little nightmares drift about my Lab. Tap one just as its ring of '
      'light hugs it to bottle it. Three of a kind brew a tamed nightmare, '
      'which sleeps a night in the Companion Nook.',
  MinigameKind.nightFlight:
      'Tap to flap through the night sky and gather lost dreams between '
      'the star arches.',
  MinigameKind.conveyorSort:
      'Dreams slide down a belt: swipe each into the right bottle before '
      'it falls off the end.',
  MinigameKind.constellation:
      'The stars show a pattern for a moment. Trace it from memory!',
  MinigameKind.haggle:
      'A price needle swings to and fro. Stop it in the sweet spot, three '
      'rounds in a row.',
};

/// The sprite of a minigame's building at [level].
String minigameBuildingAsset(MinigameKind k, int level) {
  final tier = level <= 1 ? 1 : (level <= 3 ? 2 : 3);
  return switch (k) {
    MinigameKind.nightmareRun => 'assets/3d/webp/edge/watchtower_$tier.webp',
    MinigameKind.bottle => 'assets/3d/webp/edge/nightmare_lab_$tier.webp',
    MinigameKind.nightFlight => 'assets/3d/webp/hill/luma_perch.webp',
    MinigameKind.conveyorSort =>
      'assets/3d/webp/loomworks/machine_bottler.webp',
    MinigameKind.constellation => 'assets/3d/webp/hill/observatory_closed.webp',
    MinigameKind.haggle => 'assets/3d/webp/market/market_awning.webp',
  };
}

/// Opens [kind]'s game screen.
Future<void> openMinigame(BuildContext context, MinigameKind kind) =>
    switch (kind) {
      MinigameKind.nightmareRun => showNightmareRun(context),
      MinigameKind.bottle => showBottleGame(context),
      _ => Future<void>.value(),
    };

/// Every minigame: built ones with their plays, ones that
/// can be built (with the cost), locked ones, and the ones still to come.
class MinigamesSheet extends ConsumerStatefulWidget {
  const MinigamesSheet({super.key, this.focus});

  final MinigameKind? focus;

  @override
  ConsumerState<MinigamesSheet> createState() => _MinigamesSheetState();
}

class _MinigamesSheetState extends ConsumerState<MinigamesSheet> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // A play may come back at any moment.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final focus = widget.focus;
    // The focused game first, then the playable ones, then those to come.
    final kinds = [
      ?focus,
      for (final k in MinigameKind.values)
        if (k != focus && k.def.shipped) k,
      for (final k in MinigameKind.values)
        if (k != focus && !k.def.shipped) k,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle(
          'Minigames',
          help: 'minigames',
          picture: IslandPic('menu_games', height: 64),
        ),
        Flexible(
          child: ListView(
            key: const Key('minigames-list'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            children: [
              for (final k in kinds.where((k) => k.def.shipped))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _GameCard(kind: k, game: g, expanded: k == focus),
                ),
              if (kinds.any((k) => !k.def.shipped)) ...[
                const TileHeading('Coming in a later update'),
                TileGrid(
                  tile: 120,
                  children: [
                    for (final k in kinds.where((k) => !k.def.shipped))
                      PicTile(
                        key: Key('minigame-${k.def.id}'),
                        picture: _BuildingArt(kind: k, level: 0, locked: true),
                        height: 70,
                        name: k.def.name,
                        accent: Palette.textDim,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _GameCard extends ConsumerStatefulWidget {
  const _GameCard({
    required this.kind,
    required this.game,
    required this.expanded,
  });

  final MinigameKind kind;
  final GameState game;
  final bool expanded;

  @override
  ConsumerState<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends ConsumerState<_GameCard> {
  late bool _how = widget.expanded;

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final g = widget.game;
    final k = widget.kind;
    final def = k.def;
    final now = c.now;
    final st = g.minigame(def.id);
    final available = MinigameRules.available(g, def);
    final open = available && MinigameSession.hasOpenPlay(c, k);
    final cost = MinigameRules.buildCost(g, def);
    final id = def.id;

    // Only what is out has a card of its own.
    final Widget status;
    final List<Widget> actions = [];
    String? odds;
    final plot = MinigameRules.plotOf(def);
    if (!available) {
      final unlock = Unlocks.byId[def.unlock];
      status = _Line(
        icon: Icons.lock_rounded,
        text: UnlockRules.isOpen(g, def.unlock)
            ? tr('Opens at Town Level {0}', [plot.level])
            : tr('Opens with {0}', [unlock?.title ?? def.building]),
      );
    } else if (!st.built) {
      status = _Line(icon: Icons.construction_rounded, text: tr(def.building));
      if (GrowthRules.jobAt(g, plot.id) case final job?) {
        actions.add(SizedBox(width: 260, child: JobPanel(job: job)));
      } else {
        actions.add(BuildButton(def: plot, big: true));
      }
    } else {
      status = _PlaysLine(kind: k, game: g, now: now);
      if (cost != null) {
        final can = g.dreamlight >= cost;
        actions.add(
          OutlinedButton(
            key: Key('mg-upgrade-$id'),
            onPressed: can ? () => c.buildMinigame(id) : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: Palette.text,
              minimumSize: const Size(48, 44),
              side: BorderSide(
                color: can ? Palette.moonGold : const Color(0x44F4F1FF),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Semantics(
              label: tr('Upgrade to level {0} for {1} dreamlight', [
                st.level + 1,
                formatNumber(cost),
              ]),
              excludeSemantics: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: tr('Upgrade  ')),
                    iconSpan('cur_dreamlight', size: 14),
                    TextSpan(text: ' ${formatNumber(cost)}'),
                  ],
                ),
                maxLines: 1,
                style: baloo(14, weight: 700),
              ),
            ),
          ),
        );
      }
      if (OfferRules.canAddPlay(g, id, now)) {
        actions.add(
          OutlinedButton.icon(
            key: Key('mg-extra-$id'),
            onPressed: () async {
              c.warmAd(AdPlacement.minigamePlay);
              final yes = await askOffer(
                context,
                kind: AdPlacement.minigamePlay,
                picture: 'menu_games',
                title: 'One more play',
                text: tr('+1 play of {0} today.', [tr(def.name)]),
              );
              if (yes) await c.extraPlay(id);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Palette.text,
              minimumSize: const Size(48, 48),
              side: const BorderSide(color: Palette.moonGold),
            ),
            icon: const Icon(Icons.play_circle_fill_rounded, size: 20),
            label: Txt('+1 play', style: baloo(14, weight: 700)),
          ),
        );
      }
      if (OfferRules.playGems(g, id, now) case final gems?) {
        // On the card itself: a small price is not asked about again.
        odds = playOdds(g, def);
        actions.add(
          OutlinedButton.icon(
            key: Key('mg-gems-$id'),
            onPressed: gems > g.stars
                ? null
                : () async {
                    if (await confirmSpend(
                      context,
                      ref,
                      what: tr('+1 play of {0} today.', [tr(def.name)]),
                      price: gemWords(gems),
                      big: gems >= Balance.confirmStars,
                    )) {
                      c.buyPlay(id);
                    }
                  },
            style: OutlinedButton.styleFrom(
              foregroundColor: Palette.text,
              minimumSize: const Size(48, 48),
              side: const BorderSide(color: Palette.moonGold),
            ),
            icon: const GameIcon('cur_star', size: 20),
            label: Txt(
              tr('+1 play, {0}', [gems]),
              style: baloo(14, weight: 700),
            ),
          ),
        );
      }
      final canPlay = open || MinigameRules.canStart(g, id, now);
      actions.add(
        FilledButton(
          key: Key(open ? 'mg-continue-$id' : 'mg-play-$id'),
          onPressed: canPlay && k.playable
              ? () => openMinigame(context, k)
              : null,
          child: Txt(open ? 'Finish' : 'Play'),
        ),
      );
    }

    final locked = !def.shipped || !available;
    return Semantics(
      container: true,
      label: trn(def.name),
      child: GlowCard(
        key: Key('minigame-$id'),
        color: locked ? Palette.locked : Palette.card,
        glow: open ? Palette.moonGold : (st.built ? Palette.aurora[1] : null),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Column(
                  children: [
                    _BuildingArt(kind: k, level: st.level, locked: locked),
                    if (st.built)
                      Txt(
                        tr('Lv {0}', [st.level]),
                        style: baloo(14, weight: 800, color: Palette.moonGold),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Txt(def.name, style: baloo(17, weight: 800)),
                          ),
                          IconButton(
                            key: Key('mg-how-$id'),
                            tooltip: trn(
                              trn(_how ? 'Hide how to play' : 'How to play'),
                            ),
                            onPressed: () => setState(() => _how = !_how),
                            icon: Icon(
                              _how
                                  ? Icons.expand_less_rounded
                                  : Icons.help_outline_rounded,
                              color: Palette.windowGlow,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      status,
                    ],
                  ),
                ),
              ],
            ),
            if (open)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: _Line(
                  icon: Icons.play_circle_rounded,
                  text: 'A play is waiting to be finished',
                  color: Palette.moonGold,
                ),
              ),
            if (def.shipped) ...[
              const SizedBox(height: 6),
              _Medals(def: def, best: st.best),
            ],
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _how
                  ? Padding(
                      key: Key('mg-howto-$id'),
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const LumaPortrait(size: 52, mood: LumaMood.happy),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SpeechBubble(
                              child: Txt(
                                minigameHowTo[k]!,
                                style: baloo(14, color: bubbleInk),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            if (odds != null) ...[
              const SizedBox(height: 8),
              Txt(
                odds,
                key: Key('mg-odds-$id'),
                style: baloo(14, color: Palette.textDim),
              ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: actions,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 16, color: color ?? Palette.textDim),
      const SizedBox(width: 5),
      Expanded(
        child: Txt(
          text,
          style: baloo(14, weight: 600, color: color ?? Palette.textDim),
        ),
      ),
    ],
  );
}

/// Plays in hand, as tokens; "Back soon" when they are used up (1.9: no
/// countdown).
class _PlaysLine extends StatelessWidget {
  const _PlaysLine({required this.kind, required this.game, required this.now});
  final MinigameKind kind;
  final GameState game;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final def = kind.def;
    final left = MinigameRules.playsLeft(game, def.id, now) ?? 0;
    final max = math.max(left, MinigameRules.maxPlays(game, def));
    return Semantics(
      label: left > 0 ? tr('{0} of {1} plays', [left, max]) : tr('Back soon'),
      excludeSemantics: true,
      child: Row(
        key: Key('mg-plays-${def.id}'),
        children: [
          for (var i = 0; i < max; i++)
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(right: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < left ? Palette.moonGold : const Color(0x22F4F1FF),
                border: Border.all(
                  color: i < left
                      ? const Color(0xFFFFF4D6)
                      : const Color(0x44F4F1FF),
                  width: 1.5,
                ),
              ),
              child: i < left
                  ? const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: Color(0xFF8A5A12),
                    )
                  : null,
            ),
          if (left == 0) ...[
            const SizedBox(width: 4),
            Expanded(
              child: Txt(
                'Back soon',
                key: Key('mg-soon-${def.id}'),
                style: baloo(14, weight: 700, color: Palette.text),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Medals extends StatelessWidget {
  const _Medals({required this.def, required this.best});
  final MinigameDef def;
  final double best;

  @override
  Widget build(BuildContext context) {
    final t = def.thresholds;
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final tier in MinigameTier.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TierMedal(tier: tier, size: 16),
              const SizedBox(width: 3),
              Txt(
                '${t[tier.index].round()}',
                style: baloo(14, weight: 700, color: Palette.textDim),
              ),
            ],
          ),
        if (best > 0)
          Txt(
            tr('Best {0}', [best.round()]),
            style: baloo(14, weight: 700, color: Palette.windowGlow),
          ),
      ],
    );
  }
}

class _BuildingArt extends StatelessWidget {
  const _BuildingArt({
    required this.kind,
    required this.level,
    required this.locked,
  });
  final MinigameKind kind;
  final int level;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    Widget img = Image.asset(
      minigameBuildingAsset(kind, level),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) =>
          const Icon(Icons.videogame_asset_rounded, color: Palette.textDim),
    );
    if (locked) {
      img = Opacity(
        opacity: 0.5,
        child: ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0xFF3A3470),
            BlendMode.srcATop,
          ),
          child: img,
        ),
      );
    } else if (level == 0) {
      img = Opacity(opacity: 0.55, child: img);
    }
    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          colors: [Color(0x66FFD977), Color(0x00FFD977)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: img,
    );
  }
}
