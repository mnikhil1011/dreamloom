import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/social.dart';
import '../../services/social_service.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';

/// A player's nightcapped head: the only picture of anybody (never a
/// photo).
class PlayerFace extends StatelessWidget {
  const PlayerFace(this.avatar, {super.key, this.size = 60});

  final String avatar;
  final double size;

  static Color colorOf(String avatar) =>
      Color(Social.avatars[avatar] ?? Social.avatars.values.first);

  @override
  Widget build(BuildContext context) =>
      HelperPortrait(color: colorOf(avatar), size: size);
}

/// "Here today", "2 days ago"... never an exact time.
String lastSeen(PlayerCard c) => switch (c.away) {
  0 => 'Here today',
  1 => 'Yesterday',
  < 7 => 'This week',
  < 30 => 'This month',
  _ => 'Long asleep',
};

/// A player's town in three small pictures: town level, Dawns, islands.
class PlayerFacts extends StatelessWidget {
  const PlayerFacts(this.card, {super.key, this.centred = true});

  final PlayerCard card;
  final bool centred;

  @override
  Widget build(BuildContext context) {
    Widget fact(Widget picture, int n, String words) => Semantics(
      label: tr(words, [n]),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          picture,
          const SizedBox(width: 4),
          Txt('$n', style: baloo(15, weight: 800)),
        ],
      ),
    );
    return Wrap(
      alignment: centred ? WrapAlignment.center : WrapAlignment.start,
      spacing: 12,
      runSpacing: 2,
      children: [
        fact(
          const IslandPic('map_town', height: 22),
          card.town,
          'Town level {0}',
        ),
        fact(
          const GameIcon('cur_moonstone', size: 20),
          card.dawns,
          '{0} Dawns',
        ),
        if (card.islands > 0)
          fact(
            const IslandPic('dream_boat', height: 22),
            card.islands,
            '{0} islands reached',
          ),
        if (card.badge > 0)
          fact(
            const IslandPic('menu_friends', height: 22),
            card.badge,
            '{0} friends brought to Dreamloom',
          ),
      ],
    );
  }
}
