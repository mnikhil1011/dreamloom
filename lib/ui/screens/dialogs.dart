import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';
import '../widgets/ui_zoom.dart';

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
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => UiZoom(
      child: AlertDialog(
        scrollable: true,
        title: Text('End the night?', style: baloo(20, weight: 700)),
        content: Text(
          'You’ll gain $gain moonstones and $shards dream shards, and the next '
          'night is in ${next.name}. Your looms, helpers and upgrades will '
          'reset; moonstones, shards, cards, stars and purchases stay.',
          style: baloo(14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            key: const Key('dawn-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Welcome the dawn'),
          ),
        ],
      ),
    ),
  );
  if (ok == true) await ref.read(gameProvider.notifier).dawn(town: town);
}

/// Shown on return after more than a minute away.
class WelcomeBackDialog extends ConsumerWidget {
  const WelcomeBackDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(gameProvider);
    final report = model.welcomeBack;
    final g = model.game!;
    final c = ref.read(gameProvider.notifier);
    if (report == null) return const SizedBox.shrink();
    final away = Duration(seconds: report.awaySeconds.round());
    final capped = report.creditedSeconds < report.awaySeconds;
    return AlertDialog(
      scrollable: true,
      key: const Key('welcome-back'),
      title: Text('Welcome back!', style: baloo(22, weight: 800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'The town kept dreaming for ${formatDuration(away)}.',
            textAlign: TextAlign.center,
            style: baloo(14),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GameIcon('cur_dreamlight', size: 32),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  Economy.format(report.earned, g),
                  key: const Key('welcome-amount'),
                  style: baloo(26, weight: 800, color: Palette.moonGold),
                ),
              ),
            ],
          ),
          if (capped)
            Text(
              'Your helpers rest after ${formatDuration(Duration(seconds: report.creditedSeconds.round()))}. Upgrade “Deeper sleep” to dream longer.',
              textAlign: TextAlign.center,
              style: baloo(12, color: Palette.textDim),
            ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          key: const Key('collect'),
          onPressed: () => c.collectWelcomeBack(doubled: false),
          child: const Text('Collect'),
        ),
        FilledButton(
          key: const Key('collect-x2'),
          onPressed: () => c.collectWelcomeBack(doubled: true),
          child: Text(g.removeAds ? 'Collect x2' : 'Collect x2 (ad)'),
        ),
      ],
    );
  }
}

/// The daily chest pop-up with the 7-day ladder.
class ChestDialog extends ConsumerWidget {
  const ChestDialog({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final status = Engine.chestStatus(g, now);
    final c = ref.read(gameProvider.notifier);
    return AlertDialog(
      scrollable: true,
      key: const Key('chest'),
      title: Text('Daily dream chest', style: baloo(20, weight: 800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var d = 1; d <= Balance.dailyChestStars.length; d++)
                Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: d == status.day
                        ? Palette.moonGold.withValues(alpha: 0.3)
                        : Palette.cardHigh,
                    border: Border.all(
                      color: d == status.day
                          ? Palette.moonGold
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text('Day $d', style: baloo(11, color: Palette.textDim)),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${Balance.dailyChestStars[d - 1]}'),
                            iconSpan('cur_star', size: 14),
                          ],
                        ),
                        style: baloo(15, weight: 700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Come back tomorrow to keep your streak.',
            style: baloo(12, color: Palette.textDim),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          key: const Key('claim-chest'),
          onPressed: status.available ? c.claimChest : c.dismissChest,
          child: Text(
            status.available ? 'Claim ${status.stars} stars' : 'Close',
          ),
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
    return AlertDialog(
      scrollable: true,
      key: const Key('nightmare-ad'),
      title: Text('A big nightmare!', style: baloo(20, weight: 800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GameIcon('nightmare', size: 64),
          const SizedBox(height: 8),
          Text(
            'Chase it all the way off for ${(Balance.nightmareAdRewardSeconds / 60).round()} minutes of income: '
            '${Economy.format(Engine.nightmareAdReward(g, now), g)}',
            textAlign: TextAlign.center,
            style: baloo(14),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: c.dismissNightmareAd,
          child: const Text('No thanks'),
        ),
        FilledButton(
          key: const Key('nightmare-ad-watch'),
          onPressed: c.watchNightmareAd,
          child: Text(g.removeAds ? 'Claim' : 'Watch ad'),
        ),
      ],
    );
  }
}

/// Delete save needs the word DELETE typed in.
Future<void> confirmDeleteSave(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => const UiZoom(child: _DeleteDialog()),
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
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Delete your save?', style: baloo(20, weight: 700)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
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
        child: const Text('Keep my town'),
      ),
      FilledButton(
        key: const Key('delete-confirm'),
        style: FilledButton.styleFrom(backgroundColor: Palette.danger),
        onPressed: _text.text.trim() == 'DELETE'
            ? () => Navigator.pop(context, true)
            : null,
        child: const Text('Delete'),
      ),
    ],
  );
}
