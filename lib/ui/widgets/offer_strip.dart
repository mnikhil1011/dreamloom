import 'dart:async';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/islands.dart';
import '../../config/offers.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/offers.dart';
import '../../game/model/game_state.dart';
import '../../game/model/offers_state.dart';
import '../islands/island_art.dart';
import '../islands/island_parts.dart' show HudPill;
import 'common.dart';
import 'txt.dart';

/// The words and pictures of the optional offers. Each says what it gives,
/// in numbers, before any ad plays.
abstract final class OfferText {
  static String title(Offer o) => switch (o.kind) {
    AdPlacement.dailyChest => 'Open today’s chest twice',
    AdPlacement.nightmare => 'Chase it all the way off',
    AdPlacement.dreamVisitor => 'A dream visitor',
    AdPlacement.islandHarvest => 'The same again',
    _ => '',
  };

  static String picture(Offer o) => switch (o.kind) {
    AdPlacement.dailyChest => 'menu_chest',
    AdPlacement.nightmare => 'moments/moment_nightmare_0',
    AdPlacement.dreamVisitor => 'folk/villager_blue_idle',
    _ => switch (o.island) {
      IslandId.stargarden => 'ondo',
      IslandId.dunes => 'grain',
      _ => 'nautilus_bell_1',
    },
  };

  /// The same in one glance, for a small bubble.
  static (String, String) short(Map<String, double> gift) {
    final e = gift.entries.first;
    final n = formatNumber(e.value);
    return switch (e.key) {
      'minutes' => ('cur_dreamlight', tr('{0} min', [n])),
      'double' => ('cur_dreamlight', '2x'),
      'shards' => ('cur_shard', '+$n'),
      'cards' || 'rare' => ('helper', '+$n'),
      _ => ('cur_star', '+$n'),
    };
  }

  /// Icon and words of everything in a gift.
  static List<(String, String)> gift(
    Map<String, double> gift,
    GameState g,
    DateTime now,
  ) {
    String n(double v) => formatNumber(v);
    var pearls = 0.0;
    final out = <(String, String)>[];
    for (final MapEntry(key: id, value: v) in gift.entries) {
      if (id.startsWith('pearl')) {
        pearls += v;
        continue;
      }
      out.add(switch (id) {
        'moonstones' => (
          'cur_moonstone',
          v == 1 ? tr('+1 moonstone') : tr('+{0} moonstones', [n(v)]),
        ),
        'gems' => ('cur_star', tr('+{0} gems', [n(v)])),
        'shards' => ('cur_shard', tr('+{0} moon shards', [n(v)])),
        'cards' => (
          'helper',
          v == 1 ? tr('+1 helper card') : tr('+{0} helper cards', [n(v)]),
        ),
        'rare' => (
          'helper',
          v == 1
              ? tr('+1 rare helper card')
              : tr('+{0} rare helper cards', [n(v)]),
        ),
        'minutes' => (
          'cur_dreamlight',
          tr('+{0} dreamlight ({1} minutes)', [
            Economy.format(OfferRules.income(g, v, now), g),
            n(v),
          ]),
        ),
        'double' => ('cur_dreamlight', tr('2x earnings for {0} min', [n(v)])),
        'glow' => ('cur_deepglow', tr('+{0} deepglow', [n(v)])),
        'dust' => ('cur_stardust', tr('+{0} stardust', [n(v)])),
        'fruit' => ('cur_starfruit', tr('+{0} starfruit', [n(v)])),
        'sand' => ('cur_glimmer', tr('+{0} glimmer sand', [n(v)])),
        _ => ('cur_star', '+${n(v)}'),
      });
    }
    if (pearls > 0) {
      out.add(('cur_pearl', tr('+{0} pearls, the same kinds', [n(pearls)])));
    }
    return out;
  }
}

/// "Not now" and "Watch ad", side by side and equally big.
class OfferButtons extends StatelessWidget {
  /// How far above the dock the buttons of a strip reach. The map keeps
  /// its own buttons above this, so a late second tap opens nothing.
  static const double reach = 80;

  const OfferButtons({
    super.key,
    required this.id,
    required this.free,
    required this.onNo,
    required this.onYes,
  });

  final String id;

  /// Remove ads is owned: the reward comes at once.
  final bool free;
  final VoidCallback onNo;
  final VoidCallback onYes;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: PopButton(
          key: Key('$id-no'),
          maxWidth: 400,
          outline: true,
          onPressed: onNo,
          child: const Txt('Not now'),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: PopButton(
          key: Key('$id-yes'),
          maxWidth: 400,
          onPressed: onYes,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!free) ...[
                const Icon(Icons.play_circle_fill_rounded, size: 20),
                const SizedBox(width: 5),
              ],
              Txt(free ? 'Take it' : 'Watch ad'),
            ],
          ),
        ),
      ),
    ],
  );
}

/// The dream visitor whose bubble was tapped, by when they leave.
class OpenVisitor extends Notifier<int> {
  @override
  int build() => 0;

  void open(int untilMs) => state = untilMs;
}

final openVisitorProvider = NotifierProvider<OpenVisitor, int>(OpenVisitor.new);

/// The offer whose card is up: a visitor's only once their bubble was
/// tapped.
Offer? cardOffer(Offer? o, int openVisitor) =>
    o?.kind == AdPlacement.dreamVisitor && o!.untilMs != openVisitor ? null : o;

/// The one offer that can be taken here now, on a small strip that leaves
/// by itself. Nothing opens over the game.
class OfferStrip extends ConsumerWidget {
  const OfferStrip({super.key, this.place});

  final IslandId? place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final offer = cardOffer(
      ref.watch(
        gameProvider.select(
          (m) => m.game == null || m.welcomeBack != null || m.showChest
              ? null
              : OfferRules.showing(m.game!, place, c.now),
        ),
      ),
      ref.watch(openVisitorProvider),
    );
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // "The same again" waits until the haul on top of it is closed.
    final behind = !(ModalRoute.isCurrentOf(context) ?? true);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: still ? 0 : 260),
      // With Android's animations off, Flutter runs them 20 times as fast.
      reverseDuration: Duration(
        milliseconds: SemanticsBinding.instance.disableAnimations ? 9000 : 450,
      ),
      transitionBuilder: (child, a) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) {
          // A leaving strip fades first and gives its room back after that,
          // so one more quick tap doesn't open what lies behind it.
          final leaving = a.status == AnimationStatus.reverse;
          final fade = still ? 0.0 : (a.value - 0.5) / 0.5;
          return ClipRect(
            child: Align(
              heightFactor: leaving ? min(1, a.value / 0.3) : a.value,
              child: Opacity(
                opacity: leaving ? max(0, fade) : a.value,
                child: AbsorbPointer(absorbing: leaving, child: child),
              ),
            ),
          );
        },
      ),
      child:
          offer == null || (behind && offer.kind == AdPlacement.islandHarvest)
          ? const SizedBox(width: double.infinity)
          : _Strip(
              key: ValueKey('${offer.kind.name}-${offer.untilMs}'),
              offer: offer,
            ),
    );
  }
}

class _Strip extends ConsumerStatefulWidget {
  const _Strip({super.key, required this.offer});
  final Offer offer;

  @override
  ConsumerState<_Strip> createState() => _StripState();
}

class _StripState extends ConsumerState<_Strip> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).offerSeen(widget.offer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.offer;
    final c = ref.read(gameProvider.notifier);
    final free = ref.watch(gameProvider.select((m) => m.game!.removeAds));
    final gift = OfferText.gift(o.gift, ref.read(gameProvider).game!, c.now);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: HudPill(
              key: Key('offer-${o.kind.name}'),
              radius: 20,
              edge: Palette.moonGold,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 54,
                        child: IslandPic(OfferText.picture(o), height: 54),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Txt(
                              OfferText.title(o),
                              style: baloo(16, weight: 800, height: 1.2),
                            ),
                            for (final (icon, text) in gift)
                              Row(
                                children: [
                                  GameIcon(icon, size: 20),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Txt(
                                      text,
                                      style: baloo(
                                        15,
                                        weight: 700,
                                        color: Palette.moonGold,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  OfferButtons(
                    id: 'offer',
                    free: free,
                    onNo: () => c.declineOffer(o),
                    onYes: () => unawaited(c.takeOffer(o)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const double _askPicture = 84;

/// A question the player asked for by tapping a small button: what it
/// gives, and Not now beside Watch ad.
Future<bool> askOffer(
  BuildContext context, {
  required AdPlacement kind,
  required String picture,
  required String title,
  required String text,
}) async {
  final yes = await showGameDialog<bool>(
    context,
    (context) => Consumer(
      builder: (context, ref, _) => GameDialog(
        key: Key('ask-${kind.name}'),
        title: title,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IslandPic(picture, height: _askPicture),
            const SizedBox(height: 8),
            Txt(
              text,
              textAlign: TextAlign.center,
              style: baloo(16, weight: 600),
            ),
            const SizedBox(height: 12),
            OfferButtons(
              id: 'ask',
              free: ref.watch(gameProvider.select((m) => m.game!.removeAds)),
              onNo: () => Navigator.of(context).pop(false),
              onYes: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
  return yes ?? false;
}

/// A small clock over an island's scene while something there takes time:
/// half an hour less, a few times a day.
class SpeedButton extends ConsumerWidget {
  const SpeedButton(this.island, {super.key});

  final IslandId island;

  static const _what = {
    IslandId.sleepsea: 'Your divers and the reef move on by 30 minutes.',
    IslandId.stargarden:
        'Everything that grows here moves on by 30 minutes, and so does '
        'Ondo’s run.',
    IslandId.dunes: 'Your caravans and the oases move on by 30 minutes.',
  };

  static const _pictures = {
    IslandId.sleepsea: 'nautilus_bell_1',
    IslandId.stargarden: 'ondo',
    IslandId.dunes: 'grain',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final left = ref.watch(
      gameProvider.select(
        (m) => OfferRules.canSpeedUp(m.game!, island, c.now)
            ? OfferRules.left(
                m.game!,
                c.now,
                AdPlacement.islandSpeed,
                island.name,
              )
            : 0,
      ),
    );
    if (left == 0) return const SizedBox.shrink();
    return KeepPics(
      [(_pictures[island]!, _askPicture)],
      child: Semantics(
        button: true,
        label: tr('{0} minutes less to wait', [Offers.speedMinutes]),
        excludeSemantics: true,
        child: GestureDetector(
          key: Key('speed-${island.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            c.warmAd(AdPlacement.islandSpeed);
            final yes = await askOffer(
              context,
              kind: AdPlacement.islandSpeed,
              picture: _pictures[island]!,
              title: 'Skip 30 minutes',
              text: _what[island]!,
            );
            if (yes) await c.speedUpIsland(island);
          },
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: HudPill(
                    padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GameIcon('cur_time', size: 24),
                        const SizedBox(width: 5),
                        Txt(
                          '-30 min',
                          style: baloo(15, weight: 800, height: 1.25),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
