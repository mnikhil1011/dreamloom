import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../../ui/widgets/txt.dart';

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
    child: Txt(_busy ? 'Trying…' : 'Retry'),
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
        const SheetTitle(
          'Invite friends',
          picture: IslandPic('menu_friends', height: 64),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              // What each of you gets once the friend's town has grown.
              TileGrid(
                tile: 120,
                children: [
                  PicTile(
                    picture: const IslandPic('menu_gems_0', height: 60),
                    height: 60,
                    name: 'Both of you',
                    line: tr('{0} gems', [Balance.inviterStarsPerFriend]),
                    lineColor: Palette.moonGold,
                  ),
                  PicTile(
                    picture: const IslandPic('menu_boost', height: 60),
                    height: 60,
                    name: 'Your friend',
                    line: tr('2x for {0} h', [
                      Balance.inviteeBoostHours.toInt(),
                    ]),
                    lineColor: Palette.moonGold,
                  ),
                ],
              ),
              Txt(
                tr('When their town is at level {0}.', [
                  Balance.inviteTownLevel,
                ]),
                textAlign: TextAlign.center,
                style: baloo(14, color: Palette.textDim),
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
                          Txt(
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
                            Txt(
                              'You need to be online once to get a code.',
                              key: const Key('my-code'),
                              style: baloo(15, weight: 700),
                            ),
                        ],
                      ),
                    ),
                    if (code != null)
                      IconButton(
                        tooltip: tr('Copy code'),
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
                  child: const Txt('Share invite'),
                ),
              ),
              const SizedBox(height: 14),
              Txt(
                tr('Friends who made it: {0}', [inv.friendsQualified]),
                key: const Key('friends-count'),
                style: baloo(15, weight: 700),
              ),
              if (inv.appliedCode != null)
                Txt(
                  g.invite.inviteeGiftClaimed
                      ? tr('You joined with {0}. Gift received!', [
                          inv.appliedCode,
                        ])
                      : tr(
                          'You joined with {0}. Reach Town Level {1} to unlock your gift.',
                          [inv.appliedCode, Balance.inviteTownLevel],
                        ),
                  style: baloo(14, color: Palette.textDim),
                ),
              const SizedBox(height: 10),
              Txt('Reward ladder', style: baloo(15, weight: 700)),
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
                        child: Txt(
                          tr('{0} friend{1}', [
                            t.friends,
                            t.friends == 1 ? '' : 's',
                          ]),
                          style: baloo(14, weight: 700),
                        ),
                      ),
                      Expanded(child: Txt(t.label, style: baloo(14))),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Txt(
                tr(
                  'After {0} friends, each new one gives {1} gems, up to {2}. Rewards are in-game only.',
                  [
                    Balance.inviteLadder.last.friends,
                    Balance.inviteExtraStarsAfterLadder,
                    Balance.inviteMaxFriends,
                  ],
                ),
                style: baloo(14, color: Palette.textDim),
              ),
              if (Engine.isAmbassador(g))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        iconSpan('cur_star', size: 18),
                        TextSpan(text: tr(' Dream Ambassador ')),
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
