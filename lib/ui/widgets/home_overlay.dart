import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../screens/collections_sheet.dart';
import '../screens/journal_sheet.dart';
import 'common.dart';
import 'star_flights.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import 'content_widgets.dart';
import '../../ui/widgets/txt.dart';
import 'offer_strip.dart';

/// Layers drawn over the town (never inside it): the lucid bubble, the
/// lucid chip, Harbour's tide gauge and the reveal pop-ups. On the other
/// tabs ([town] false) only the pop-ups show.
class HomeOverlay extends ConsumerWidget {
  const HomeOverlay({super.key, required this.home, this.town = true});

  final HomeController home;
  final bool town;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final lucidVisible = town && Engine.lucidVisible(g, now);
    final lucidActive = town && Engine.lucidActive(g, now);
    // Not over Welcome back's buttons.
    final tides =
        town &&
        g.townDef.twist == TownTwist.tides &&
        ref.watch(gameProvider.select((m) => m.welcomeBack == null));
    // The dock floats over the lower edge.
    final dock = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        if (lucidVisible)
          Positioned.fill(bottom: dock, child: const LucidBubble()),
        if (lucidActive)
          Positioned(
            right: 10,
            top: 8,
            child: IgnorePointer(
              child: _Chip(
                key: const Key('lucid-chip'),
                color: Palette.aurora[2],
                text: tr('x{0} LUCID {1}', [
                  LucidMoments.multiplierValue(g).round(),
                  formatDuration(LucidMoments.remaining(g, now)),
                ]),
              ),
            ),
          ),
        if (tides)
          Positioned(
            left: 8,
            bottom: 8 + dock,
            // Nor over an open station card.
            child: ListenableBuilder(
              listenable: home,
              builder: (_, _) => home.selected == null
                  ? const TideGauge()
                  : const SizedBox.shrink(),
            ),
          ),
        // What can be taken for an ad, just above the dock; never over an
        // open station card.
        if (town)
          Positioned(
            left: 8,
            right: 8,
            bottom: 4 + dock,
            child: ListenableBuilder(
              listenable: home,
              builder: (_, _) => home.selected == null
                  ? const OfferStrip()
                  : const SizedBox.shrink(),
            ),
          ),
        // Pop-ups stack under the top bar, clear of the card's buttons at
        // the bottom, one below the other and never on top of each other.
        const Positioned(
          left: 12,
          right: 12,
          top: 38,
          child: Column(children: [RevealToast(), AchievementToast()]),
        ),
        const Positioned.fill(child: StarFlights()),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8),
      ],
    ),
    child: Txt(
      text,
      maxLines: 1,
      style: baloo(14, weight: 800, color: Palette.skyTop),
    ),
  );
}

/// The lucid moment: a glowing bubble that drifts in the sky. Tap it for
/// x7 income. Holds still (and still works) with reduced motion.
class LucidBubble extends ConsumerStatefulWidget {
  const LucidBubble({super.key});

  @override
  ConsumerState<LucidBubble> createState() => _LucidBubbleState();
}

class _LucidBubbleState extends ConsumerState<LucidBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const size = 64.0;
      return AnimatedBuilder(
        animation: _float,
        builder: (context, child) {
          final t = _float.value * 2 * math.pi;
          final x = box.maxWidth * 0.62 + math.sin(t) * 10 - size / 2;
          final y =
              math.min(box.maxHeight * 0.32, 90.0) +
              math.cos(t * 2) * 6 -
              size / 2;
          return Stack(
            children: [
              Positioned(
                left: x.clamp(0.0, math.max(0.0, box.maxWidth - size)),
                top: y.clamp(0.0, math.max(0.0, box.maxHeight - size)),
                child: child!,
              ),
            ],
          );
        },
        child: Semantics(
          button: true,
          label: tr('Lucid moment. Tap for seven times the income'),
          child: GestureDetector(
            key: const Key('lucid-bubble'),
            behavior: HitTestBehavior.opaque,
            onTap: ref.read(gameProvider.notifier).tapLucid,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white,
                    Palette.aurora[2].withValues(alpha: 0.85),
                    Palette.aurora[1].withValues(alpha: 0.2),
                  ],
                  stops: const [0, 0.55, 1],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Palette.aurora[2].withValues(alpha: 0.7),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Txt(
                  'x${LucidMoments.multiplierValue(ref.read(gameProvider).game!).round()}',
                  style: baloo(18, weight: 800, color: Palette.skyTop),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Harbour City: the tide multiplier on a small gauge, and the high-tide
/// bonus when it can be collected.
class TideGauge extends ConsumerWidget {
  const TideGauge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final tide = Engine.tide(g, now);
    final high = Engine.highTideAvailable(g, now);
    final level = ((tide - Towns.tideMin) / (Towns.tideMax - Towns.tideMin))
        .clamp(0.0, 1.0);
    return Container(
      key: const Key('tide-gauge'),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: Palette.card.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: high ? Palette.moonGold : const Color(0x339FD8FF),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.waves_rounded, size: 16, color: Color(0xFF9FD8FF)),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(
                tr('Tide x{0}', [tide.toStringAsFixed(2)]),
                key: const Key('tide-value'),
                style: baloo(14, weight: 800),
              ),
              SizedBox(
                width: 64,
                child: SoftBar(
                  value: level,
                  height: 4,
                  color: high ? Palette.moonGold : const Color(0xFF9FD8FF),
                ),
              ),
            ],
          ),
          if (high) ...[
            const SizedBox(width: 6),
            PopButton(
              key: const Key('high-tide-collect'),
              minWidth: 64,
              semanticLabel: 'Collect the high tide bonus',
              onPressed: c.collectHighTide,
              child: const Txt('Collect'),
            ),
          ] else
            const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Shows the oldest reveal for a few seconds, then the next. A rare
/// dream then folds into a small chip (it used to sit over the town all
/// night in the playtest); tap the chip to see it again.
class RevealToast extends ConsumerStatefulWidget {
  const RevealToast({super.key});

  static const Duration showFor = Duration(milliseconds: 3200);

  /// How long the rare-dream chip stays after its pop-up.
  static const Duration chipFor = Duration(seconds: 90);

  @override
  ConsumerState<RevealToast> createState() => _RevealToastState();
}

class _RevealToastState extends ConsumerState<RevealToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: RevealToast.showFor,
  )..addStatusListener(_onStatus);
  int? _showing;
  Reveal? _current;

  /// The last rare dream, folded into a chip, and whether it is opened.
  Reveal? _chip;
  bool _expanded = false;
  Timer? _chipTimer;
  Timer? _expandTimer;

  /// Times the toast when animations are off: an AnimationController
  /// would run 20x faster then (the toast flashed for 0.16 s) and would
  /// still tick every frame.
  Timer? _timer;

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) _done();
  }

  void _done() {
    if (!mounted) return;
    final r = _current;
    _showing = null;
    _current = null;
    if (r != null && r.kind == RevealKind.dream) {
      _chip = r;
      _expanded = false;
      _chipTimer?.cancel();
      _chipTimer = Timer(RevealToast.chipFor, () {
        if (mounted) setState(() => _chip = null);
      });
    }
    ref.read(gameProvider.notifier).dismissReveal();
  }

  /// The chip's X (or a swipe): gone until the next rare dream.
  void _closeChip() {
    _chipTimer?.cancel();
    _expandTimer?.cancel();
    setState(() => _chip = null);
  }

  void _expand(bool open) {
    _expandTimer?.cancel();
    if (open) {
      _expandTimer = Timer(RevealToast.showFor, () {
        if (mounted) setState(() => _expanded = false);
      });
    }
    setState(() => _expanded = open);
  }

  @override
  void dispose() {
    _chipTimer?.cancel();
    _expandTimer?.cancel();
    _timer?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reveals = ref.watch(gameProvider.select((m) => m.reveals));
    if (reveals.isEmpty) {
      final chip = _chip;
      if (chip == null) return const SizedBox.shrink();
      return _expanded
          ? Semantics(
              button: true,
              label: tr('{0}. {1}. Tap to fold', [chip.title, chip.detail]),
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('reveal-chip-open'),
                onTap: () => _expand(false),
                child: _card(chip),
              ),
            )
          : _DreamChip(
              reveal: chip,
              onTap: () => _expand(true),
              onClose: _closeChip,
            );
    }
    final r = reveals.first;
    final motion = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_showing != r.serial) {
      _showing = r.serial;
      _current = r;
      _timer?.cancel();
      if (motion) {
        // Started after this frame: starting it during build would
        // rebuild the animated child mid-build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _showing == r.serial) _life.forward(from: 0);
        });
      } else {
        _life.value = 0;
        _timer = Timer(RevealToast.showFor, _done);
      }
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _life,
        builder: (context, child) {
          final t = _life.value;
          final o = motion
              ? (t < 0.1 ? t / 0.1 : (t > 0.85 ? (1 - t) / 0.15 : 1.0))
              : 1.0;
          final s = motion
              ? 0.9 + 0.1 * Curves.easeOutBack.transform(math.min(1, t * 6))
              : 1.0;
          return Opacity(
            opacity: o.clamp(0.0, 1.0),
            child: Transform.scale(scale: s, child: child),
          );
        },
        child: _card(r),
      ),
    );
  }

  Widget _card(Reveal r) {
    final color = r.rarity != null
        ? rarityColor(r.rarity!)
        : switch (r.kind) {
            RevealKind.dream => Palette.aurora[2],
            RevealKind.duplicate => Palette.textDim,
            _ => Palette.moonGold,
          };
    final Widget icon = switch (r.kind) {
      RevealKind.card => Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(r.color ?? 0xFFFFFFFF).withValues(alpha: 0.35),
          border: Border.all(color: color, width: 2),
        ),
        child: GameIcon(r.icon ?? '', size: 26),
      ),
      RevealKind.dream || RevealKind.duplicate => DreamOrb(
        color: color,
        found: true,
        size: 40,
        seed: r.serial,
      ),
      RevealKind.goal => Icon(Icons.flag_rounded, color: color, size: 32),
    };
    return Container(
      key: Key('reveal-${r.kind.name}'),
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
      decoration: BoxDecoration(
        color: Palette.card.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 18),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  r.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baloo(14, weight: 800, color: color),
                ),
                Txt(
                  r.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baloo(14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Achievement! ..." for a few seconds when one becomes claimable, so
/// rewards don't pile up unseen (22 did in the playtest). Tap it to open
/// the Journal. The Journal button keeps pulsing until they are claimed.
class AchievementToast extends ConsumerStatefulWidget {
  const AchievementToast({super.key});

  static const Duration showFor = Duration(milliseconds: 3500);

  @override
  ConsumerState<AchievementToast> createState() => _AchievementToastState();
}

class _AchievementToastState extends ConsumerState<AchievementToast> {
  /// Claimable achievements already announced (or there at launch).
  late Set<String> _known;
  List<AchievementDef> _fresh = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _known = _claimable(ref.read(gameProvider).game!);
  }

  static Set<String> _claimable(GameState g) => {
    for (final a in Engine.claimableAchievements(g)) a.id,
  };

  void _onCount(int? before, int after) {
    if (before == null || after <= before) {
      if (after < (before ?? 0)) {
        _known = _claimable(ref.read(gameProvider).game!);
      }
      return;
    }
    final g = ref.read(gameProvider).game!;
    final now = Engine.claimableAchievements(g);
    final fresh = [
      for (final a in now)
        if (!_known.contains(a.id)) a,
    ];
    _known = {for (final a in now) a.id};
    // At first they wait in the Journal: nothing talks over Luma.
    if (fresh.isEmpty || !Calm.news(g)) return;
    _timer?.cancel();
    _timer = Timer(AchievementToast.showFor, () {
      if (mounted) setState(() => _fresh = const []);
    });
    setState(() => _fresh = fresh);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(
      gameProvider.select((m) => Engine.claimableAchievements(m.game!).length),
      _onCount,
    );
    final fresh = _fresh;
    final motion = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final Widget child;
    if (fresh.isEmpty) {
      child = const SizedBox.shrink(key: ValueKey('none'));
    } else {
      final stars = fresh.fold<int>(0, (s, a) => s + a.stars);
      final title = fresh.length == 1
          ? tr('Achievement! {0}', [fresh.single.title])
          : tr('{0} achievements!', [fresh.length]);
      child = Semantics(
        key: const Key('achievement-toast'),
        button: true,
        liveRegion: true,
        label: tr('{0}. {1} stars to claim in the Journal', [title, stars]),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            _timer?.cancel();
            setState(() => _fresh = const []);
            JournalSheet.open(context);
          },
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340, minHeight: 44),
            padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
            decoration: BoxDecoration(
              color: Palette.card.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Palette.moonGold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Palette.moonGold.withValues(alpha: 0.45),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  color: Palette.moonGold,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: tr('{0}  +{1} ', [title, stars])),
                        iconSpan('cur_star', size: 14),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: baloo(14, weight: 800),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: motion ? const Duration(milliseconds: 220) : Duration.zero,
      child: child,
    );
  }
}

/// A rare dream folded away: a small orb and "Rare dream". Tap to open.
class _DreamChip extends StatelessWidget {
  const _DreamChip({
    required this.reveal,
    required this.onTap,
    required this.onClose,
  });

  final Reveal reveal;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final color = Palette.aurora[2];
    final chip = Semantics(
      button: true,
      label: tr('{0}. Tap to show', [reveal.title]),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('reveal-chip'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // 48 dp tall to tap, drawn smaller.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.fromLTRB(4, 3, 34, 3),
              decoration: BoxDecoration(
                color: Palette.card.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DreamOrb(
                    color: color,
                    found: true,
                    size: 20,
                    seed: reveal.serial,
                  ),
                  const SizedBox(width: 5),
                  Txt(
                    'Rare dream',
                    maxLines: 1,
                    style: baloo(14, weight: 800, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Dismissible(
      key: ValueKey('dismiss-dream-${reveal.serial}'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => onClose(),
      child: Stack(
        children: [
          chip,
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 48,
            child: CloseX(onTap: onClose),
          ),
        ],
      ),
    );
  }
}
