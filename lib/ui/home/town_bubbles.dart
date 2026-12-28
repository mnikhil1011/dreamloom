import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/growth.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../../game/model/game_state.dart';
import '../../game/model/offers_state.dart';
import '../build/build_sheet.dart';
import '../build/builder_look.dart' show buildingName;
import '../islands/island_art.dart';
import '../screens/dialogs.dart';
import '../shop/get_sheet.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/offer_strip.dart';
import '../widgets/town_dock.dart';
import '../widgets/txt.dart';
import '../world/world_camera.dart';
import 'calm.dart';
import 'flow_strip.dart';
import 'home_controller.dart';
import 'mission_slot.dart';
import 'side_icons.dart' show formatShortTime;
import 'station_cards.dart';
import 'upgrade_chip.dart';

/// What floats over the town itself (2.0): how long each builder needs,
/// with the two ways to hurry, and what a dream visitor brings.
class TownBubbles extends ConsumerWidget {
  const TownBubbles({
    super.key,
    required this.home,
    required this.placeOf,
    required this.chips,
    required this.onOpen,
    required this.crowd,
  });

  final HomeController home;

  /// Where a building site stands, by the building's map id.
  final WorldPoint? Function(String id) placeOf;

  /// The buildings with a price tag now.
  final List<TownChip> Function(GameState g) chips;
  final void Function(StationRef r) onOpen;

  /// Where the buildings' hearts are: a price tag keeps off them.
  final Iterable<Offset> Function() crowd;

  /// The dream visitor waits about here, in the square.
  static const WorldPoint visitorAt = WorldPoint(-0.4, 2.8, 1.2);

  /// The icons at the sides keep this much.
  static const double side = 84;

  /// Mission, 2x button and dock.
  static const double low = 168;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (jobs, quiet) = ref.watch(
      gameProvider.select(
        (m) => (
          m.game!.growth.jobs,
          m.welcomeBack != null || Calm.learning(m.game!),
        ),
      ),
    );
    // The time left goes on.
    final now = ref.watch(
      gameProvider.select((_) => c.now.millisecondsSinceEpoch ~/ 1000),
    );
    final offer = ref.watch(
      gameProvider.select(
        (m) => m.showChest ? null : OfferRules.showing(m.game!, null, c.now),
      ),
    );
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final welcome = ref.watch(
      gameProvider.select((m) => m.welcomeBack != null),
    );
    final visitor =
        !quiet &&
            offer?.kind == AdPlacement.dreamVisitor &&
            ref.watch(openVisitorProvider) != offer!.untilMs
        ? offer
        : null;
    final open = [
      if (!quiet)
        for (final j in jobs)
          if (GrowthRules.left(j, c.now) > Duration.zero) j,
    ];
    // The one begun last shows its buttons; a tap on another opens it.
    final wide =
        open.where((j) => j.id == ref.watch(_wideJob)).firstOrNull ??
        open.lastOrNull;
    final pad = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: Listenable.merge([home, home.camera]),
        builder: (context, _) {
          final tags = welcome ? const <TownChip>[] : chips(g);
          if (home.selected != null) return const SizedBox.shrink();
          final top = pad.top + FlowStrip.hud + 56;
          final bottom = math.max(top, box.maxHeight - pad.bottom - low);
          final taken = <Rect>[
            // The parcel of a mission lies there.
            if (GoalRules.current(g)?.done ?? false)
              MissionParcel.rectOf(home, box.biggest, pad),
          ];
          // Over its place, or beside whatever already hangs there; none
          // when there is no room left.
          Widget? at(WorldPoint p, Size size, Widget child) {
            final s = home.camera.toScreen(p);
            final low = math.max(top, bottom - size.height);
            final double x = (s.dx - size.width / 2).clamp(
              side,
              math.max(side, box.maxWidth - side - size.width),
            );
            final double y = (s.dy - size.height).clamp(top, low);
            Rect? free;
            for (final r in [
              Rect.fromLTWH(x, y, size.width, size.height),
              for (final t in taken) ...[
                Rect.fromLTWH(x, t.bottom + 6, size.width, size.height),
                Rect.fromLTWH(
                  x,
                  t.top - 6 - size.height,
                  size.width,
                  size.height,
                ),
              ],
            ]) {
              if (r.top < top || r.top > low) continue;
              if (taken.any((t) => t.inflate(4).overlaps(r))) continue;
              if (free == null || (r.top - y).abs() < (free.top - y).abs()) {
                free = r;
              }
            }
            if (free == null) return null;
            taken.add(free);
            return Positioned.fromRect(rect: free, child: child);
          }

          // A price tag: under, over or beside its building, wherever it
          // hides least of the others.
          final hearts = crowd().toList();
          Widget? tag(WorldPoint p, Size size, Widget child) {
            final s = home.camera.toScreen(p);
            final z = home.camera.zoom;
            final w = size.width, h = size.height;
            Rect? best;
            var least = 1 << 20;
            for (final (dx, dy) in [
              (-w / 2, 8.0),
              (-w / 2, -h - 78 * z),
              (34 * z, -h / 2 - 20 * z),
              (-w - 34 * z, -h / 2 - 20 * z),
              (-w / 2, 34.0),
            ]) {
              final double y = (s.dy + dy).clamp(
                top,
                math.max(top, bottom - h),
              );
              // The icons at the sides keep their room: a column on one
              // side, the event at the top of the other.
              final near = y < top + 130 ? side : 8.0;
              final r = Rect.fromLTWH(
                (s.dx + dx).clamp(
                  side,
                  math.max(side, box.maxWidth - w - near),
                ),
                y,
                w,
                h,
              );
              if (taken.any((t) => t.inflate(4).overlaps(r))) continue;
              final hides = hearts.where(r.inflate(10).contains).length;
              if (hides < least) {
                least = hides;
                best = r;
              }
            }
            // Only over a nightmare or a little star: those won't wait, but
            // the price will.
            if (best == null || least >= 3) return null;
            taken.add(best);
            return Positioned.fromRect(rect: best, child: child);
          }

          bool seen(WorldPoint p) {
            final s = home.camera.toScreen(p);
            return s.dx > -20 &&
                s.dx < box.maxWidth + 20 &&
                s.dy > top - 40 &&
                s.dy < bottom + 60;
          }

          return Stack(
            children: [
              for (final j in [?wide, ...open.where((j) => j != wide)])
                if (placeOf(j.id) case final p? when seen(p))
                  ?at(
                    WorldPoint(p.x, p.z, 1.5),
                    j == wide && JobBubble.hurries(j, c)
                        ? JobBubble.wide
                        : JobBubble.small,
                    JobBubble(
                      key: Key('job-${j.id}'),
                      job: j,
                      open: j == wide,
                      second: now,
                    ),
                  ),
              for (final t in tags)
                if (seen(t.pos))
                  ?tag(
                    t.pos,
                    t.at.spriteId == home.focus
                        ? UpgradeChip.size
                        : UpgradeChip.slim,
                    UpgradeChip(
                      key: ValueKey('chip-${t.at.spriteId}'),
                      at: t.at,
                      offer: t.offer,
                      hand: t.hand,
                      buyKey: home.chipKeys.putIfAbsent(
                        t.at.spriteId,
                        GlobalKey.new,
                      ),
                      onOpen: () => onOpen(t.at),
                      open: t.at.spriteId == home.focus,
                    ),
                  ),
              if (visitor != null)
                ?at(visitorAt, VisitorBubble.size, VisitorBubble(visitor)),
            ],
          );
        },
      ),
    );
  }
}

/// The construction whose buttons the player asked for.
class _WideJob extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String id) => state = id;
}

final _wideJob = NotifierProvider<_WideJob, String?>(_WideJob.new);

const _paper = BoxDecoration(
  color: Color(0xF2FFF8EE),
  borderRadius: BorderRadius.all(Radius.circular(18)),
  boxShadow: [BoxShadow(color: Color(0x55000010), blurRadius: 8)],
);
const _ink = Color(0xFF3B2D80);

/// The clock over a construction: how long still, half an hour less for an
/// ad, or done now for gems. One tap each, no sheet.
class JobBubble extends ConsumerWidget {
  const JobBubble({
    super.key,
    required this.job,
    required this.open,
    required this.second,
  });

  final BuildJob job;
  final bool open;

  /// Only here so that the clock is drawn again.
  final int second;

  static const Size wide = Size(176, 92);
  static const Size small = Size(84, 48);

  /// Whether there is anything to hurry: the last seconds go by alone.
  static bool hurries(BuildJob j, GameController c) =>
      GrowthRules.left(j, c.now).inSeconds > Builders.freeSeconds;

  static Future<void> finish(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final c = ref.read(gameProvider.notifier);
    final gems = GrowthRules.skipGems(c.game, id, c.now);
    if (gems == null) return;
    if (gems > c.game.stars) return GetSheet.open(context);
    if (await confirmSpend(
      context,
      ref,
      what: tr('Finish the building now.'),
      price: tr('{0} gems', [gems]),
      big: gems >= Balance.confirmStars,
    )) {
      c.finishBuild(id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = c.game;
    final left = GrowthRules.left(job, c.now);
    final hurry = hurries(job, c);
    final clock = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.construction_rounded, size: 16, color: _ink),
        const SizedBox(width: 4),
        Txt(
          formatDuration(left),
          key: Key('job-time-${job.id}'),
          style: baloo(16, weight: 800, color: _ink).tabular,
        ),
      ],
    );
    final box = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: !open || !hurry
          ? DecoratedBox(
              decoration: _paper,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(padding: const EdgeInsets.all(8), child: clock),
              ),
            )
          : DecoratedBox(
              decoration: _paper,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                child: Column(
                  children: [
                    Expanded(child: FittedBox(child: clock)),
                    const SizedBox(height: 2),
                    Row(children: _buttons(context, ref, g, c, left)),
                  ],
                ),
              ),
            ),
    );
    return Semantics(
      container: true,
      label: tr('{0}, {1} left', [
        buildingName(g, job.id),
        formatDuration(left),
      ]),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => open && hurry
            ? unawaited(BuildSheet.open(context, job.id))
            : hurry
            ? ref.read(_wideJob.notifier).open(job.id)
            : null,
        child: box,
      ),
    );
  }

  List<Widget> _buttons(
    BuildContext context,
    WidgetRef ref,
    GameState g,
    GameController c,
    Duration left,
  ) {
    final gems = GrowthRules.skipGems(g, job.id, c.now) ?? 0;
    final ends = left.inSeconds <= Builders.adSeconds;
    final cuts = GrowthRules.canCut(g, job.id, c.now);
    return [
      if (cuts)
        Expanded(
          child: _Go(
            key: Key('job-ad-${job.id}'),
            color: Palette.aurora[0],
            say: ends
                ? tr(g.removeAds ? 'Finish now, free' : 'Finish now: watch ad')
                : tr(
                    g.removeAds
                        ? '{0} min less, free'
                        : '{0} min less: watch ad',
                    [(Builders.adSeconds / 60).round()],
                  ),
            onTap: () => unawaited(c.cutBuildWithAd(job.id)),
            children: [
              if (!g.removeAds)
                const Icon(
                  Icons.play_circle_fill_rounded,
                  size: 20,
                  color: Palette.skyTop,
                ),
              Txt(
                ends
                    ? 'Finish'
                    : tr('−{0} min', [(Builders.adSeconds / 60).round()]),
                style: baloo(14, weight: 800, color: Palette.skyTop),
              ),
            ],
          ),
        ),
      if (cuts) const SizedBox(width: 6),
      Expanded(
        child: _Go(
          key: Key('job-gems-${job.id}'),
          color: Palette.gem,
          say: tr('Finish with {0} gems', [gems]),
          onTap: () => unawaited(finish(context, ref, job.id)),
          children: [
            const GameIcon('cur_star', size: 20),
            Txt('$gems', style: baloo(17, weight: 800, color: Palette.skyTop)),
          ],
        ),
      ),
    ];
  }
}

class _Go extends StatelessWidget {
  const _Go({
    super.key,
    required this.color,
    required this.say,
    required this.onTap,
    required this.children,
  });

  final Color color;
  final String say;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: say,
    excludeSemantics: true,
    child: Bounce(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              for (final (i, w) in children.indexed) ...[
                if (i > 0) const SizedBox(width: 4),
                w,
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Over a dream visitor: what they bring. The tap only opens the offer
/// above the dock; nothing plays before its own button.
class VisitorBubble extends ConsumerStatefulWidget {
  const VisitorBubble(this.offer, {super.key});

  final Offer offer;

  static const Size size = Size(136, 64);

  @override
  ConsumerState<VisitorBubble> createState() => _VisitorBubbleState();
}

class _VisitorBubbleState extends ConsumerState<VisitorBubble> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).offerSeen(widget.offer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final o = widget.offer;
    final gift = OfferText.gift(o.gift, c.game, c.now);
    final (icon, text) = OfferText.short(o.gift);
    return Semantics(
      button: true,
      label: '${tr('A dream visitor')}: ${gift.map((e) => e.$2).join(', ')}',
      excludeSemantics: true,
      child: Bounce(
        key: const Key('visitor-bubble'),
        onTap: () => ref.read(openVisitorProvider.notifier).open(o.untilMs),
        child: Container(
          decoration: _paper.copyWith(
            border: Border.all(color: Palette.moonGold, width: 3),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.1,
              child: Row(
                children: [
                  IslandPic(OfferText.picture(o), height: 46),
                  const SizedBox(width: 4),
                  GameIcon(icon, size: 24),
                  const SizedBox(width: 3),
                  Txt(text, style: baloo(17, weight: 800, color: _ink)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 2x button (2.0), at the thumb's left: an hour for an ad, up to four
/// in the bank. The first press is Luma's present.
class BoostButton extends ConsumerWidget {
  const BoostButton({super.key});

  static Future<void> press(BuildContext context, WidgetRef ref) async {
    final c = ref.read(gameProvider.notifier);
    final g = c.game;
    if (OfferRules.giftReady(g) && Engine.canAddBoost(g, c.now)) {
      return c.boostWithAd();
    }
    if (!Engine.canAddBoost(g, c.now)) return c.say('Boost is full');
    if (OfferRules.enough(g, c.now) || OfferRules.boostsLeft(g, c.now) <= 0) {
      return c.say(
        OfferRules.boostsLeft(g, c.now) <= 0 || OfferRules.doneToday(g, c.now)
            ? 'More tomorrow'
            : 'Back after a break',
      );
    }
    c.warmAd(AdPlacement.boost);
    final yes = await askOffer(
      context,
      kind: AdPlacement.boost,
      picture: 'menu_boost',
      title: 'Twice the dreamlight',
      text: tr('{0} more hour of 2x. Up to {1} hours add up.', [
        Engine.boostHoursFor(g, Balance.boostHours).round(),
        Balance.boostMaxHours.round(),
      ]),
    );
    if (yes) await c.boostWithAd();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    if (Calm.learning(g)) return const SizedBox.shrink();
    final left = Duration(
      milliseconds: math.max(0, g.boostEndMs - c.now.millisecondsSinceEpoch),
    );
    final free = OfferRules.giftReady(g) && Engine.canAddBoost(g, c.now);
    return RoundButton(
      key: const Key('open-boost'),
      label: free
          ? 'Free!'
          : left > Duration.zero
          ? formatShortTime(left)
          : tr('+{0}h', [Balance.boostHours.round()]),
      say: left > Duration.zero
          ? tr('2x dreamlight, {0} left', [formatDuration(left)])
          : tr('2x dreamlight'),
      dot: free,
      film: !free && !g.removeAds,
      ring: left > Duration.zero
          ? left.inSeconds / (Balance.boostMaxHours * 3600)
          : null,
      icon: Txt(
        '2x',
        style: baloo(20, weight: 800, color: Palette.moonGold, height: 1),
      ),
      onTap: () => unawaited(press(context, ref)),
    );
  }
}
