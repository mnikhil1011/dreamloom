import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../../game/model/game_state.dart';
import '../guide/luma_bubble.dart';
import '../islands/island_art.dart';
import '../widgets/chest_show.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/content_widgets.dart';
import '../../ui/widgets/txt.dart';

/// Luma's letter to a town from before 1.9: what is new, in three short
/// lines. Everything they had is still there.
class TownLetter extends ConsumerWidget {
  const TownLetter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    Widget line(Widget picture, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 52, height: 46, child: Center(child: picture)),
          const SizedBox(width: 10),
          Expanded(child: Txt(text, style: baloo(15, weight: 600))),
        ],
      ),
    );
    return GameDialog(
      key: const Key('town-letter'),
      title: 'A letter from Luma',
      onClose: c.readLetter,
      centreActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Txt(
            'Good news: the town never starts again! All you built stays, '
            'for good.',
            textAlign: TextAlign.center,
            style: baloo(16, weight: 700),
          ),
          const SizedBox(height: 8),
          line(
            const IslandPic('menu_rank', height: 44),
            tr('Your town is at Town Level {0}. Everything you buy lifts it.', [
              g.growth.level,
            ]),
          ),
          line(
            const IslandPic('showpieces/prop_scaffold', height: 44),
            'Builders put up new places while you do other things.',
          ),
          line(
            const GameIcon('cur_star', size: 38),
            'Stars are gems now. You kept every one.',
          ),
        ],
      ),
      actions: [
        PopButton(
          key: const Key('letter-ok'),
          minWidth: 160,
          onPressed: c.readLetter,
          child: const Txt('Lovely!'),
        ),
      ],
    );
  }
}

/// Asks before Back on the Town leaves the game (1.5).
Future<bool> confirmLeave(BuildContext context) async =>
    await showGameDialog<bool>(
      context,
      (context) => GameDialog(
        key: const Key('leave-dialog'),
        title: 'Leave Dreamloom?',
        content: Txt(
          'Your town is saved. Your helpers go on working while '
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

  /// What the chest of day [day] holds, besides its card.
  static List<(String, String)> holds(GameState g, int day, DateTime now) {
    final c = ChestStatus(available: true, day: day);
    return [
      if (c.stars > 0) ('cur_star', '${c.stars}'),
      if (c.minutes > 0)
        (
          'cur_dreamlight',
          Economy.format(OfferRules.income(g, c.minutes * 1.0, now), g),
        ),
      if (c.shards > 0) ('cur_shard', '${c.shards}'),
    ];
  }

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final status = Engine.chestStatus(g, now);
    final c = ref.read(gameProvider.notifier);
    final days = Balance.dailyChestStars.length;
    // The week's big day comes in a finer chest.
    final look = status.day % days == 0 ? ChestLook.star : ChestLook.moon;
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
              for (final (icon, text) in holds(g, day, now))
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameIcon(icon, size: big ? 20 : 16),
                      const SizedBox(width: 3),
                      Txt(text, style: baloo(big ? 17 : 15, weight: 700)),
                    ],
                  ),
                ),
            if (Engine.chestHasCards(g, date.add(const Duration(hours: 12))))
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
          _WaitingChest(ready: status.available, look: look),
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
            status.waited
                ? 'Welcome back! The chest waited for you.'
                : 'Miss a day? The chest waits for you.',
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
                    playChest(context, look);
                    flyReward(
                      context,
                      stars: status.stars,
                      shards: status.shards,
                    );
                    c.claimChest();
                  }
                : close,
            child: Txt(status.available ? 'Open the chest' : 'Close'),
          ),
        ),
      ],
    );
  }
}

/// The chest itself: while something is inside it cannot keep still.
class _WaitingChest extends StatefulWidget {
  const _WaitingChest({required this.ready, required this.look});

  final bool ready;
  final ChestLook look;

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
    child: IslandPic(widget.look.shut, height: widget.ready ? 104 : 72),
  );
}

/// Once, when something first takes its time: offers notifications, with
/// one to look at. Android's own prompt comes only after a yes.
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
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SampleNudge(),
          const SizedBox(height: 12),
          Txt(
            'We’ll tell you when a building is done or a friend needs you.',
            textAlign: TextAlign.center,
            style: baloo(16, weight: 700),
          ),
          const SizedBox(height: 4),
          Txt(
            'At most 2 a day, never at night. You can change it in Settings.',
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
        ],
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

/// What one looks like on the phone.
class _SampleNudge extends StatelessWidget {
  const _SampleNudge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F1FF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        const LumaPortrait(size: 46),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(
                'Luma',
                style: baloo(
                  15,
                  weight: 800,
                  height: 1.2,
                  color: const Color(0xFF35276E),
                ),
              ),
              Txt(
                'The builders are done. Come and see!',
                style: baloo(
                  14,
                  weight: 600,
                  height: 1.2,
                  color: const Color(0xFF5A4C8E),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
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
