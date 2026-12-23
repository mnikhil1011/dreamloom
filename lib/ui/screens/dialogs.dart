import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/number_format.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/towns.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/content_widgets.dart';
import '../../ui/widgets/txt.dart';

/// Asks before ending the night.
Future<void> confirmDawn(
  BuildContext context,
  WidgetRef ref, {
  int? town,
}) async {
  final g = ref.read(gameProvider).game!;
  final gain = Economy.dawnGain(g);
  final shards = Engine.shardsForDawn(g, ref.read(gameProvider.notifier).now);
  final next = Towns.all[town ?? g.town];
  final ok = await showGameDialog<bool>(
    context,
    (context) => GameDialog(
      title: 'End the night?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Txt(
            tr(
              'You’ll gain {0} moonstones and {1} dream shards. The next night is in {2}.',
              [formatCount(gain), formatCount(shards), next.name],
            ),
            style: baloo(15),
          ),
          const SizedBox(height: 10),
          const _KeepReset(
            key: Key('dawn-keeps'),
            title: 'You keep',
            mark: Icons.check_circle_rounded,
            color: Color(0xFF39D3A6),
            items: [
              ('cur_moonstone', null, 'Moonstones and shards'),
              ('cur_star', null, 'Stars and purchases'),
              (null, Icons.style_rounded, 'Cards and companions'),
              (null, Icons.park_rounded, 'The Moon Tree'),
            ],
          ),
          const SizedBox(height: 8),
          const _KeepReset(
            key: Key('dawn-resets'),
            title: 'Starts again',
            mark: Icons.refresh_rounded,
            color: Color(0xFFFFB454),
            items: [
              ('cur_dreamlight', null, 'Dreamlight'),
              (null, Icons.house_rounded, 'Looms and buildings'),
              (null, Icons.bedtime_rounded, 'Helpers and keepers'),
              (null, Icons.upgrade_rounded, 'Upgrades'),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Txt('Not yet'),
        ),
        FilledButton(
          key: const Key('dawn-confirm'),
          onPressed: () => Navigator.pop(context, true),
          child: const Txt('Welcome the dawn'),
        ),
      ],
    ),
  );
  if (ok == true) await ref.read(gameProvider.notifier).dawn(town: town);
}

/// One half of the Dawn confirm: what stays, or what starts again.
class _KeepReset extends StatelessWidget {
  const _KeepReset({
    super.key,
    required this.title,
    required this.mark,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData mark;
  final Color color;

  /// (game icon, or a plain icon, and the words).
  final List<(String?, IconData?, String)> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(mark, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Txt(title, style: baloo(15, weight: 800, color: color)),
          ),
        ],
      ),
      for (final (svg, icon, text) in items)
        Padding(
          padding: const EdgeInsets.only(left: 8, top: 3),
          child: Row(
            children: [
              svg != null
                  ? GameIcon(svg, size: 18)
                  : Icon(icon, size: 18, color: Palette.text),
              const SizedBox(width: 8),
              Expanded(child: Txt(text, style: baloo(14))),
            ],
          ),
        ),
    ],
  );
}

/// Asks before Back on the Town leaves the game (1.5).
Future<bool> confirmLeave(BuildContext context) async =>
    await showGameDialog<bool>(
      context,
      (context) => GameDialog(
        key: const Key('leave-dialog'),
        title: 'Leave Dreamloom?',
        content: Txt(
          'Your town is saved. Keepers and helpers go on working while '
          'you are away.',
          style: baloo(15),
        ),
        actions: [
          TextButton(
            key: const Key('leave-stay'),
            onPressed: () => Navigator.pop(context, false),
            child: const Txt('Stay'),
          ),
          FilledButton(
            key: const Key('leave-go'),
            onPressed: () => Navigator.pop(context, true),
            child: const Txt('Leave'),
          ),
        ],
      ),
    ) ??
    false;

/// The daily chest: today and the next six days as a calendar strip. Pops
/// up when a chest waits; the Journal opens it any time ([browse]).
class ChestDialog extends ConsumerWidget {
  const ChestDialog({super.key, required this.now, this.browse = false});

  final DateTime now;

  /// Opened by the player: closing just closes it.
  final bool browse;

  static Future<void> open(BuildContext context, DateTime now) =>
      showGameDialog<void>(context, (_) => ChestDialog(now: now, browse: true));

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final status = Engine.chestStatus(g, now);
    final c = ref.read(gameProvider.notifier);
    final days = Balance.dailyChestStars.length;
    void close() =>
        browse ? Navigator.of(context).maybePop() : c.dismissChest();
    Widget tile(int i) {
      final day = (status.day - 1 + i) % days + 1;
      final today = i == 0;
      final big = day == days;
      final cards = Engine.chestCards(ChestStatus(available: true, day: day));
      final date = DateTime(now.year, now.month, now.day + i);
      return Container(
        key: Key('chest-day-$i'),
        width: big ? 92 : 76,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: today
              ? Palette.moonGold.withValues(alpha: 0.3)
              : Palette.cardHigh,
          border: Border.all(
            color: today || big ? Palette.moonGold : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Txt(
                today ? 'Today' : _weekdays[date.weekday - 1],
                style: baloo(14, color: Palette.textDim),
              ),
            ),
            if (today && !status.available)
              const Icon(Icons.check_circle_rounded, color: Palette.moonGold)
            else
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${Balance.dailyChestStars[day - 1]}'),
                    iconSpan('cur_star', size: big ? 20 : 14),
                  ],
                ),
                style: baloo(big ? 20 : 15, weight: 700),
              ),
            Txt(
              big ? '+ rare card' : '+ card',
              textAlign: TextAlign.center,
              style: baloo(14, color: rarityColor(cards.cardRarity)),
            ),
          ],
        ),
      );
    }

    return GameDialog(
      key: const Key('chest'),
      title: 'Daily dream chest',
      onClose: close,
      centreActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _WaitingChest(ready: status.available),
          Txt(
            tr('Day {0} of {1}', [status.day, days]),
            style: baloo(16, weight: 800),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [for (var i = 0; i < days; i++) tile(i)],
          ),
          const SizedBox(height: 8),
          Txt(
            status.graced
                ? 'You missed a day, and your streak is safe. That works once a week.'
                : 'One missed day a week is fine.',
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
        ],
      ),
      actions: [
        Builder(
          builder: (context) => FilledButton(
            key: const Key('claim-chest'),
            onPressed: status.available
                ? () {
                    flyReward(context, stars: status.stars);
                    c.claimChest();
                  }
                : close,
            child: Txt(
              status.available
                  ? tr('Claim {0} stars', [status.stars])
                  : 'Close',
            ),
          ),
        ),
      ],
    );
  }
}

/// The chest itself: while something is inside it cannot keep still.
class _WaitingChest extends StatefulWidget {
  const _WaitingChest({required this.ready});

  final bool ready;

  @override
  State<_WaitingChest> createState() => _WaitingChestState();
}

class _WaitingChestState extends State<_WaitingChest>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_WaitingChest oldWidget) {
    super.didUpdateWidget(oldWidget);
    _run();
  }

  void _run() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.ready && !still) {
      if (!_a.isAnimating) _a.repeat();
    } else {
      _a
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (_, child) {
      // A wait, then a rattle with a little hop.
      final t = ((_a.value - 0.55) / 0.45).clamp(0.0, 1.0);
      final shake = math.sin(t * math.pi * 6) * (1 - t) * 0.09;
      return Transform.translate(
        offset: Offset(0, -8 * math.sin(t * math.pi)),
        child: Transform.rotate(
          angle: t == 0 ? 0 : shake,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      );
    },
    child: IslandPic('menu_chest', height: widget.ready ? 104 : 72),
  );
}

/// Once, after the first Welcome back: offers notifications. Android's own
/// prompt comes only after a yes.
class NudgeDialog extends ConsumerWidget {
  const NudgeDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    return GameDialog(
      key: const Key('nudge-ask'),
      title: 'Want a nudge?',
      onClose: () => c.answerNudges(yes: false),
      centreActions: true,
      content: Txt(
        'Dreamloom can tell you when your keepers’ storage is full, a game try is ready or an event starts. '
        'At most 2 a day and never at night. You can change it in Settings.',
        textAlign: TextAlign.center,
        style: baloo(15),
      ),
      actions: [
        TextButton(
          key: const Key('nudge-no'),
          onPressed: () => c.answerNudges(yes: false),
          child: const Txt('No thanks'),
        ),
        FilledButton(
          key: const Key('nudge-yes'),
          onPressed: () => c.answerNudges(yes: true),
          child: const Txt('Yes please'),
        ),
      ],
    );
  }
}

/// Offered on every 5th nightmare.
class NightmareAdDialog extends ConsumerWidget {
  const NightmareAdDialog({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    return GameDialog(
      key: const Key('nightmare-ad'),
      title: 'A big nightmare!',
      onClose: c.dismissNightmareAd,
      centreActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GameIcon('nightmare', size: 64),
          const SizedBox(height: 8),
          Txt(
            tr('Chase it all the way off for {0} minutes of income: {1}', [
              (Balance.nightmareAdRewardSeconds / 60).round(),
              Economy.format(Engine.nightmareAdReward(g, now), g),
            ]),
            textAlign: TextAlign.center,
            style: baloo(14),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: c.dismissNightmareAd,
          child: const Txt('No thanks'),
        ),
        FilledButton(
          key: const Key('nightmare-ad-watch'),
          onPressed: c.watchNightmareAd,
          child: Txt(g.removeAds ? 'Claim' : 'Watch ad'),
        ),
      ],
    );
  }
}

/// Delete save needs the word DELETE typed in.
Future<void> confirmDeleteSave(BuildContext context, WidgetRef ref) async {
  final ok = await showGameDialog<bool>(
    context,
    (context) => const _DeleteDialog(),
  );
  if (ok == true) await ref.read(gameProvider.notifier).deleteSave();
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameDialog(
    title: 'Delete your save?',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Txt(
          'All progress will be lost. Purchases come back through Restore. '
          'Type DELETE to confirm.',
          style: baloo(14),
        ),
        TextField(
          key: const Key('delete-field'),
          controller: _text,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Txt('Keep my town'),
      ),
      FilledButton(
        key: const Key('delete-confirm'),
        style: FilledButton.styleFrom(backgroundColor: Palette.danger),
        onPressed: _text.text.trim() == 'DELETE'
            ? () => Navigator.pop(context, true)
            : null,
        child: const Txt('Delete'),
      ),
    ],
  );
}

/// Asks before a big spend of stars or shards (1.5). True at once for a
/// small one, or when the player ticked "Don't ask again".
Future<bool> confirmSpend(
  BuildContext context,
  WidgetRef ref, {
  required String what,
  required String price,
  required bool big,
}) async {
  if (!big || !ref.read(gameProvider).game!.settings.confirmSpend) return true;
  final ask = await showGameDialog<bool>(
    context,
    (_) => _SpendDialog(what: what, price: price),
  );
  if (ask == null) return false;
  if (!ask) {
    ref
        .read(gameProvider.notifier)
        .updateSettings((s) => s.copyWith(confirmSpend: false));
  }
  return true;
}

/// Pops whether to keep asking; null means "don't spend".
class _SpendDialog extends StatefulWidget {
  const _SpendDialog({required this.what, required this.price});

  final String what;
  final String price;

  @override
  State<_SpendDialog> createState() => _SpendDialogState();
}

class _SpendDialogState extends State<_SpendDialog> {
  bool _never = false;

  @override
  Widget build(BuildContext context) => GameDialog(
    key: const Key('spend-dialog'),
    title: tr('Spend {0}?', [widget.price]),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Txt(widget.what, style: baloo(15)),
        CheckboxListTile(
          key: const Key('spend-never'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Txt("Don't ask again", style: baloo(14)),
          value: _never,
          onChanged: (v) => setState(() => _never = v ?? false),
        ),
      ],
    ),
    actions: [
      TextButton(
        key: const Key('spend-no'),
        onPressed: () => Navigator.pop(context),
        child: const Txt('Not now'),
      ),
      FilledButton(
        key: const Key('spend-yes'),
        onPressed: () => Navigator.pop(context, !_never),
        child: const Txt('Spend'),
      ),
    ],
  );
}
