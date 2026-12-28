import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/week.dart';
import '../../game/engine/engine.dart';
import '../widgets/ad_gift_button.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/txt.dart';

/// Wednesday's wheel: one big button, one spin, one prize.
class LanternWheel extends ConsumerStatefulWidget {
  const LanternWheel({super.key});

  @override
  ConsumerState<LanternWheel> createState() => _LanternWheelState();
}

class _LanternWheelState extends ConsumerState<LanternWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) _stopped();
      });

  /// Turns, in whole circles, before and after the spin.
  double _from = 0;
  double _to = 0;

  /// The field it lands on, and the one it stands on.
  int? _field;
  int? _won;
  bool _busy = false;
  GameController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c = ref.read(gameProvider.notifier);
  }

  @override
  void dispose() {
    // Closed while it turned: the cards show over the town.
    final c = _c;
    if (_field != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => c?.wheelStopped());
    }
    _turn.dispose();
    super.dispose();
  }

  void _stopped() {
    if (!mounted || _field == null) return;
    setState(() {
      _won = _field;
      _field = null;
      _busy = false;
      _from = _to;
    });
    _c?.wheelStopped();
  }

  Future<void> _spin({bool ad = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _won = null;
    });
    final field = await _c!.spinWheel(ad: ad);
    if (!mounted) return;
    if (field == null) {
      setState(() => _busy = false);
      return;
    }
    _field = field;
    // The pointer is at the top; field n begins n eighths round.
    final stop = 1 - (field + 0.5) / Week.wheel.length;
    _to = _from.floorToDouble() + 4 + stop;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _stopped();
    } else {
      await _turn.forward(from: 0).orCancel.catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          free: WeekRules.freeSpin(g, c.now),
          tickets: g.week.tickets,
          sure: Week.sureAt - g.week.sinceBig,
          ad: WeekRules.canAdSpin(g, c.now),
          noAds: g.removeAds,
        );
      }),
    );
    final can = v.free || v.tickets > 0;
    final won = _won == null ? null : Week.wheel[_won!];
    return Column(
      children: [
        const SizedBox(height: 10),
        Semantics(
          label: tr(Week.wheelName),
          child: SizedBox.square(
            dimension: 264,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _turn,
                    builder: (context, child) => Transform.rotate(
                      angle:
                          2 *
                          math.pi *
                          (_busy && _field != null
                              ? _from +
                                    (_to - _from) *
                                        Curves.easeOutCubic.transform(
                                          _turn.value,
                                        )
                              : _from),
                      child: child,
                    ),
                    child: const _Fields(),
                  ),
                ),
                const Positioned(
                  top: -14,
                  child: Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 52,
                    color: Palette.moonGold,
                    shadows: [Shadow(blurRadius: 8)],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Always as high, so the button stays under the thumb.
        SizedBox(
          height: 32,
          child: won == null
              ? null
              : FittedBox(
                  child: Row(
                    key: const Key('wheel-won'),
                    children: [
                      Txt('You got', style: baloo(17, weight: 800)),
                      const SizedBox(width: 8),
                      WheelPrize(won),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 4),
        PopButton(
          key: const Key('wheel-spin'),
          minWidth: 200,
          maxWidth: 320,
          onPressed: can && !_busy ? _spin : null,
          child: Txt(
            v.free
                ? tr('Free spin!')
                : v.tickets == 1
                ? tr('Spin (1 ticket)')
                : tr('Spin ({0} tickets)', [v.tickets]),
          ),
        ),
        if (!_busy && v.ad) ...[
          const SizedBox(height: 8),
          AdGiftButton(
            id: 'wheel-ad',
            free: v.noAds,
            label: tr('One more spin'),
            kind: AdPlacement.wheelSpin,
            onTap: () => _spin(ad: true),
          ),
        ],
        const SizedBox(height: 8),
        Txt(
          // Not while it turns: the count would give the prize away.
          _busy
              ? ''
              : v.sure == 1
              ? tr('The next spin is the big one!')
              : tr('The big one comes in {0} spins or sooner', [v.sure]),
          key: const Key('wheel-sure'),
          textAlign: TextAlign.center,
          style: baloo(15, color: Palette.textDim),
        ),
        const SizedBox(height: 4),
        const WheelPrize(
          WheelField(
            0,
            reward: Reward(stars: 5, cards: 1, cardRarity: Rarity.epic),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          key: const Key('wheel-odds'),
          onPressed: () =>
              unawaited(showGameSheet<void>(context, (_) => const WheelOdds())),
          child: Txt(
            'All prizes and chances',
            style: baloo(
              14,
              color: Palette.textDim,
            ).copyWith(decoration: TextDecoration.underline),
          ),
        ),
      ],
    );
  }
}

/// What a field gives, in words.
class WheelPrize extends StatelessWidget {
  const WheelPrize(this.field, {super.key});

  final WheelField field;

  @override
  Widget build(BuildContext context) => field.minutes > 0
      ? Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GameIcon('cur_dreamlight', size: 18),
            const SizedBox(width: 4),
            Txt(
              tr('{0} min of dreamlight', [field.minutes]),
              style: baloo(15, weight: 800),
            ),
          ],
        )
      : RewardChips(field.reward);
}

/// How likely each prize of the wheel is.
class WheelOdds extends StatelessWidget {
  const WheelOdds({super.key});

  @override
  Widget build(BuildContext context) {
    final all = Week.wheel.fold(0, (n, f) => n + f.weight);
    return Column(
      key: const Key('wheel-odds-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle(Week.wheelName),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              for (final f in Week.wheel)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: WheelPrize(f),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Txt(
                        '${(100 * f.weight / all).round()}%',
                        style: baloo(17, weight: 800).tabular,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The wheel without its prizes, for a button or a day.
class MiniWheel extends StatelessWidget {
  const MiniWheel({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const _WheelPainter(_Fields._tones),
  );
}

class _Fields extends StatelessWidget {
  const _Fields();

  static const _tones = [
    Color(0xFF5B49B8),
    Color(0xFF3F7FB8),
    Color(0xFF7A4FB0),
    Color(0xFF3E8F8A),
    Color(0xFFB0683F),
    Color(0xFF9A4F8E),
    Color(0xFF4F6FC8),
    Color(0xFFE0A83C),
  ];

  @override
  Widget build(BuildContext context) {
    final n = Week.wheel.length;
    return CustomPaint(
      painter: const _WheelPainter(_tones),
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (i, f) in Week.wheel.indexed)
            Transform.rotate(
              angle: 2 * math.pi * (i + 0.5) / n,
              child: Transform.translate(
                offset: const Offset(0, -80),
                child: _FieldPic(f, big: i == n - 1),
              ),
            ),
        ],
      ),
    );
  }
}

class _FieldPic extends StatelessWidget {
  const _FieldPic(this.field, {required this.big});

  final WheelField field;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final r = field.reward;
    final (Widget pic, String text) = big
        ? (
            const Icon(
              Icons.card_giftcard_rounded,
              size: 34,
              color: Color(0xFF35276E),
            ),
            '',
          )
        : field.minutes > 0
        ? (const GameIcon('cur_dreamlight', size: 28), '${field.minutes}m')
        : r.stars > 0
        ? (const GameIcon('cur_star', size: 26), '${r.stars}')
        : r.shards > 0
        ? (const GameIcon('cur_shard', size: 26), '${r.shards}')
        : (
            Icon(
              Icons.style_rounded,
              size: 28,
              color: rarityColor(r.cardRarity),
            ),
            '${r.cards}',
          );
    return MediaQuery.withNoTextScaling(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          pic,
          if (text.isNotEmpty) Txt(text, style: baloo(16, weight: 800)),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.tones);

  final List<Color> tones;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    // Thinner lines on a small one, but not as thin as its size asks.
    final k = math.sqrt(size.shortestSide / 264);
    final r = size.shortestSide / 2 - 5 * k;
    final rect = Rect.fromCircle(center: centre, radius: r);
    final step = 2 * math.pi / tones.length;
    final paint = Paint();
    for (final (i, c) in tones.indexed) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * step,
        step,
        true,
        paint..color = c,
      );
    }
    final line = Paint()
      ..color = Palette.moonGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * k;
    canvas
      ..drawCircle(centre, r, line)
      ..drawCircle(centre, r * 0.19, paint..color = const Color(0xFF2F2468))
      ..drawCircle(centre, r * 0.19, line..strokeWidth = 3 * k);
    // A lantern where two fields meet.
    for (var i = 0; i < tones.length; i++) {
      final a = -math.pi / 2 + i * step;
      canvas.drawCircle(
        centre + Offset(math.cos(a), math.sin(a)) * r,
        5 * k,
        paint..color = const Color(0xFFFFF1A8),
      );
    }
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}
