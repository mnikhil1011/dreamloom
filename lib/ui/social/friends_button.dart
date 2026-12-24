import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../config/social.dart';
import '../widgets/town_dock.dart';
import 'social_sheet.dart';

/// Friends, league, clan and chat on the town map, from the first Dawn
/// on (before it, the Journal has them): with how many things wait, and
/// straight to the tab where they do.
class FriendsButton extends ConsumerWidget {
  const FriendsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Social.on ||
        !ref.watch(gameProvider.select((m) => m.game!.dawnCount > 0))) {
      return const SizedBox.shrink();
    }
    final (friends, clan) = ref.watch(
      socialProvider.select((s) => (s.friendsCount, s.clanDot)),
    );
    return FloatPicture(
      key: const Key('friends-button'),
      label: 'Friends',
      picture: 'menu_friends',
      count: friends + (clan ? 1 : 0),
      onTap: () => unawaited(
        SocialSheet.open(
          context,
          tab: friends == 0 && clan ? SocialTab.clan : SocialTab.friends,
        ),
      ),
    );
  }
}
