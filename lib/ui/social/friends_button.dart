import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../config/social.dart';
import '../widgets/town_dock.dart';
import 'social_sheet.dart';

/// Friends, league, clan and chat on the town map, from Town Level 6
/// on (before it, the Journal has them): with how many things wait, and
/// straight to the tab where they do.
class FriendsButton extends ConsumerWidget {
  const FriendsButton({super.key});

  static const int fromLevel = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Social.on ||
        !ref.watch(
          gameProvider.select((m) => m.game!.growth.level >= fromLevel),
        )) {
      return const SizedBox.shrink();
    }
    final (:friends, :clan) = ref.watch(socialDotsProvider);
    return RoundButton(
      key: const Key('friends-button'),
      label: 'Friends',
      icon: const Icon(Icons.group_rounded, size: 28, color: Color(0xFFFFF4D6)),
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
