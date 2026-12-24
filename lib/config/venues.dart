/// Places people visit (1.8). Each is built once with dreamlight, then has
/// something to do: put a show on, watch it, take what it earned. A new
/// kind of place is one more entry here, its art and its spot on the map.
library;

class ShowDef {
  const ShowDef({
    required this.name,
    required this.icon,
    required this.seconds,
    required this.pays,
    this.level = 1,
  });

  final String name;

  /// Its picture (a sprite name).
  final String icon;
  final int seconds;

  /// What it earns, in seconds of the town's income.
  final int pays;

  /// The place's level that brings it.
  final int level;
}

class VenueDef {
  const VenueDef({
    required this.id,
    required this.name,
    required this.earned,
    required this.cost,
    required this.growth,
    required this.shows,
  });

  /// Saved: never rename.
  final String id;
  final String name;

  /// Dreamlight earned before its plot shows.
  final double earned;

  /// To build it; each level after costs [growth] times the one before.
  final double cost;
  final double growth;
  final List<ShowDef> shows;
}

abstract final class Venues {
  static const theater = VenueDef(
    id: 'theater',
    name: 'Dream Theater',
    earned: 220,
    cost: 150,
    growth: 2.4,
    shows: [
      ShowDef(name: 'Puppet show', icon: 'show_puppet', seconds: 20, pays: 12),
      ShowDef(
        name: 'Nightmare play',
        icon: 'show_nightmare',
        seconds: 180,
        pays: 60,
        level: 3,
      ),
      ShowDef(
        name: 'Dream opera',
        icon: 'show_opera',
        seconds: 1200,
        pays: 360,
        level: 6,
      ),
    ],
  );

  static const all = [theater];

  static final Map<String, VenueDef> byId = {for (final v in all) v.id: v};

  /// Each level adds this share to what shows earn.
  static const double levelBonus = 0.1;

  // ------------------------------------------------------------- cheering

  /// A tap on someone at work: they hurry, for this many seconds of the
  /// town's income, at most once every [cheerGapMs].
  static const double cheerSeconds = 0.2;
  static const int cheerGapMs = 330;
}
