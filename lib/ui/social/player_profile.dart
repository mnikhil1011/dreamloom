import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/social.dart';
import '../../services/social_service.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'player_look.dart';
import 'safety.dart';
import 'visit_screen.dart';

/// A player up close: a friend, a clanmate or someone from the league.
class PlayerProfile extends ConsumerWidget {
  const PlayerProfile(this.who, {super.key, this.extra = const []});

  final PlayerCard who;

  /// More that can be done with them here (a clan leader's choices).
  final List<Widget> extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final model = ref.watch(socialProvider);
    // The latest word on them: gifts given while this is open.
    final known = model.friends.where((f) => f.uid == who.uid).firstOrNull;
    final f = known ?? who;
    final friend = known != null;
    Future<void> sure(
      String title,
      String line,
      String yes,
      Future<void> Function(String) then,
    ) async {
      final ok = await showGameDialog<bool>(
        context,
        (context) => GameDialog(
          title: title,
          content: Txt(line, style: baloo(15)),
          actions: [
            TextButton(
              key: const Key('report-player'),
              onPressed: () => reportDialog(context, ref, {'uid': who.uid}),
              child: const Txt('Report'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Txt('Cancel'),
            ),
            FilledButton(
              key: const Key('sure'),
              style: FilledButton.styleFrom(backgroundColor: Palette.danger),
              onPressed: () => Navigator.pop(context, true),
              child: Txt(yes),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      Navigator.pop(context);
      await then(who.uid);
    }

    return GameDialog(
      title: who.name,
      centreActions: true,
      content: Column(
        key: const Key('profile'),
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerFace(who.avatar, size: 100, frame: who.frame),
          const SizedBox(height: 6),
          Txt(lastSeen(who), style: baloo(14, color: Palette.textDim)),
          const SizedBox(height: 8),
          PlayerFacts(who),
          if (friend) ...[
            const SizedBox(height: 8),
            Hearts(f.points, size: 22),
          ],
          const SizedBox(height: 10),
          PopButton(
            key: const Key('visit-friend'),
            onPressed: () => VisitScreen.open(context, f),
            child: const Txt('Visit their town'),
          ),
          const SizedBox(height: 12),
          if (!friend)
            TextButton(
              key: const Key('add-player'),
              onPressed: model.busy.contains(f.uid)
                  ? null
                  : () async {
                      final why = await c.addPlayer(f.uid);
                      if (why != null) {
                        ref.read(gameProvider.notifier).say(why);
                      }
                    },
              child: const Txt('Ask to be friends'),
            )
          else
            Txt(
              f.canGift ? 'Send a gift with…' : 'Gift sent for today',
              key: const Key('gift-line'),
              style: baloo(14, weight: 700, color: Palette.moonGold),
            ),
          if (friend && f.canGift)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final sticker in Social.stickers)
                  Semantics(
                    button: true,
                    label: tr('Send a gift: {0}', [tr(sticker)]),
                    child: InkResponse(
                      key: Key('sticker-$sticker'),
                      radius: 26,
                      onTap: model.busy.contains(f.uid)
                          ? null
                          : () async {
                              final why = await c.sendGift(
                                f.uid,
                                sticker: sticker,
                              );
                              if (why != null) {
                                ref.read(gameProvider.notifier).say(why);
                              }
                            },
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(child: StickerPicture(sticker)),
                      ),
                    ),
                  ),
              ],
            ),
          ...extra,
        ],
      ),
      actions: [
        if (friend)
          TextButton(
            key: const Key('remove-friend'),
            onPressed: () => sure(
              tr('Part ways with {0}?', [who.name]),
              'You can be friends again any time.',
              'Remove',
              c.removeFriend,
            ),
            child: const Txt('Remove'),
          ),
        TextButton(
          key: const Key('block-player'),
          onPressed: () => sure(
            tr('Block {0}?', [who.name]),
            'You won’t see each other anywhere in the game. They are not told.',
            'Block',
            c.block,
          ),
          child: Txt('Block', style: baloo(14, color: Palette.danger)),
        ),
      ],
    );
  }
}
