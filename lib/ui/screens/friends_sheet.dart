import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';

/// Asks the invite server for a code again.
class _RetryCode extends ConsumerStatefulWidget {
  const _RetryCode();

  @override
  ConsumerState<_RetryCode> createState() => _RetryCodeState();
}

class _RetryCodeState extends ConsumerState<_RetryCode> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => PopButton(
    key: const Key('code-retry'),
    minWidth: 72,
    semanticLabel: 'Try to get your code again',
    onPressed: _busy
        ? null
        : () async {
            setState(() => _busy = true);
            await ref.read(gameProvider.notifier).retryInviteCode();
            if (mounted) setState(() => _busy = false);
          },
    child: Text(_busy ? 'Trying…' : 'Retry'),
  );
}

/// Invite a friend: your code, Share, friends who joined, reward ladder.
class FriendsSheet extends ConsumerWidget {
  const FriendsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final inv = g.invite;
    final code = inv.myCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Invite friends'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                'When a friend you invite reaches their first Dawn, you both '
                'get ${Balance.inviterStarsPerFriend} stars, and they get a '
                '${Balance.inviteeBoostHours.toInt()}-hour boost.',
                style: baloo(14),
              ),
              const SizedBox(height: 12),
              GlowCard(
                glow: Palette.moonGold,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your code',
                            style: baloo(14, color: Palette.textDim),
                          ),
                          if (code != null)
                            SelectableText(
                              code,
                              key: const Key('my-code'),
                              style: baloo(
                                22,
                                weight: 800,
                                color: Palette.moonGold,
                              ),
                            )
                          else
                            Text(
                              'You need to be online once to get a code.',
                              key: const Key('my-code'),
                              style: baloo(15, weight: 700),
                            ),
                        ],
                      ),
                    ),
                    if (code != null)
                      IconButton(
                        tooltip: 'Copy code',
                        onPressed: () =>
                            Clipboard.setData(ClipboardData(text: code)),
                        icon: const Icon(Icons.copy_rounded),
                      )
                    else
                      const _RetryCode(),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: PopButton(
                  key: const Key('share-invite'),
                  onPressed: c.shareInvite,
                  child: const Text('Share invite'),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Friends who reached Dawn: ${inv.friendsQualified}',
                key: const Key('friends-count'),
                style: baloo(15, weight: 700),
              ),
              if (inv.appliedCode != null)
                Text(
                  g.invite.inviteeGiftClaimed
                      ? 'You joined with ${inv.appliedCode}. Gift received!'
                      : 'You joined with ${inv.appliedCode}. Reach your first Dawn to unlock your gift.',
                  style: baloo(14, color: Palette.textDim),
                ),
              const SizedBox(height: 10),
              Text('Reward ladder', style: baloo(15, weight: 700)),
              const SizedBox(height: 4),
              for (final t in Balance.inviteLadder)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(
                        inv.friendsRewarded >= t.friends
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: Palette.moonGold,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 72,
                        child: Text(
                          '${t.friends} friend${t.friends == 1 ? '' : 's'}',
                          style: baloo(14, weight: 700),
                        ),
                      ),
                      Expanded(child: Text(t.label, style: baloo(14))),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                'After ${Balance.inviteLadder.last.friends} friends, each new one gives '
                '${Balance.inviteExtraStarsAfterLadder} stars, up to '
                '${Balance.inviteMaxFriends}. Rewards are in-game only.',
                style: baloo(14, color: Palette.textDim),
              ),
              if (Engine.isAmbassador(g))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        iconSpan('cur_star', size: 18),
                        const TextSpan(text: ' Dream Ambassador '),
                        iconSpan('cur_star', size: 18),
                      ],
                    ),
                    key: const Key('ambassador'),
                    textAlign: TextAlign.center,
                    style: baloo(16, weight: 800, color: Palette.moonGold),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
