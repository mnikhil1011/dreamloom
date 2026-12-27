import '../../config/murmurs.dart';
import '../model/game_state.dart';
import 'seeded.dart';
import '../../core/i18n.dart';

/// The Morning Murmur: picks the current dream headline from the time and
/// the player's game, and fills in its placeholders.
abstract final class MorningMurmur {
  static bool _fits(GameState s, Murmur m, DateTime now) => switch (m.when) {
    MurmurWhen.always => true,
    MurmurWhen.grownTown => s.growth.level >= Murmurs.grownLevel,
    MurmurWhen.hasHelper => s.looms.any((l) => l.hasHelper),
    MurmurWhen.inVillage => s.town == 0,
    MurmurWhen.inHarbour => s.town == 1,
    MurmurWhen.inIsles => s.town == 2,
    MurmurWhen.hasRareDream => s.collection.isNotEmpty,
    MurmurWhen.bigTown => s.growth.level >= Murmurs.bigLevel,
    MurmurWhen.boosted => now.millisecondsSinceEpoch < s.boostEndMs,
  };

  /// Headlines that may run for this game right now.
  static List<Murmur> eligible(GameState s, DateTime now) => [
    for (final m in Murmurs.all)
      if (_fits(s, m, now)) m,
  ];

  /// The headline for [now]: changes every [Murmurs.changeMinutes].
  static String headline(GameState s, DateTime now) {
    final list = eligible(s, now);
    final slot = now.millisecondsSinceEpoch ~/ (Murmurs.changeMinutes * 60000);
    return fill(s, list[Seeded.below(list.length, slot, 31)].text);
  }

  /// Replaces placeholders with the player's own details.
  static String fill(GameState s, String text) {
    final looms = s.townDef.looms;
    var helper = looms.first.helperName;
    var loom = looms.first.name;
    for (var i = s.looms.length - 1; i >= 0; i--) {
      if (s.looms[i].hasHelper) {
        helper = looms[i].helperName;
        loom = looms[i].name;
        break;
      }
    }
    return tr(text)
        .replaceAll('{helper}', tr(helper))
        .replaceAll('{loom}', tr(loom))
        .replaceAll('{town}', tr(s.townDef.name))
        .replaceAll('{level}', '${s.growth.level}')
        .replaceAll('{moonstones}', '${s.moonstones}')
        .replaceAll('{dreams}', '${s.collection.length}');
  }
}
