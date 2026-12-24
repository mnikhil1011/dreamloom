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
  const PlayerFace(this.avatar, {super.key, this.size = 60, this.frame = 0});

  final String avatar;
  final double size;

  /// Last week's place in the league, 1 to 3: a ring of gold, silver or
  /// bronze.
  final int frame;

  static const List<Color> rings = [
    Color(0xFFFFD45E),
    Color(0xFFDDE4F5),
    Color(0xFFE39A63),
  ];

  static Color colorOf(String avatar) => Color(
    Social.avatars[avatar] ??
        Social.kindCaps[avatar]?.$1 ??
        Social.avatars.values.first,
  );

  @override
  Widget build(BuildContext context) {
    final face = HelperPortrait(color: colorOf(avatar), size: size);
    if (frame < 1 || frame > 3) return face;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: rings[frame - 1].withValues(alpha: 0.18),
        border: Border.all(color: rings[frame - 1], width: size * 0.05),
      ),
      child: Padding(padding: EdgeInsets.all(size * 0.05), child: face),
    );
  }
}

/// How close a friend is: up to five hearts.
class Hearts extends StatelessWidget {
  const Hearts(this.points, {super.key, this.size = 14});

  final int points;
  final double size;

  @override
  Widget build(BuildContext context) {
    final level = Social.friendLevel(points);
    return Semantics(
      label: tr('Friendship level {0}', [level]),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= Social.friendLevels.length; i++)
            Icon(
              i <= level
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: size,
              color: i <= level ? const Color(0xFFFF9FC8) : Palette.textDim,
            ),
        ],
      ),
    );
  }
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

/// The sticker on a gift.
class StickerPicture extends StatelessWidget {
  const StickerPicture(this.sticker, {super.key, this.size = 34});

  final String sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (sticker) {
      'moon' => (Icons.nightlight_round, const Color(0xFFFFE7A3)),
      'star' => (Icons.star_rounded, Palette.moonGold),
      'heart' => (Icons.favorite_rounded, const Color(0xFFFF7FB0)),
      'sleep' => (Icons.bedtime_rounded, const Color(0xFF9FB4FF)),
      'cake' => (Icons.cake_rounded, const Color(0xFFFFB08A)),
      _ => (Icons.volunteer_activism_rounded, const Color(0xFFB99BFF)),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF17143E),
        border: Border.all(color: color, width: size * 0.06),
      ),
      child: Icon(icon, size: size * 0.6, color: color),
    );
  }
}
