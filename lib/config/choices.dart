/// Plots with a choice (1.9): one spot, two or three buildings to pick
/// from. Each suits one way of playing and earns about the same for a
/// player who plays that way. A rebuild keeps the level.
library;

import 'roster.dart';
import 'stations.dart';
import 'venues.dart';

class PlotChoice {
  const PlotChoice({
    required this.id,
    required this.name,
    required this.line,
    required this.way,
  });

  /// Saved: never rename.
  final String id;
  final String name;
  final String line;
  final PlayWay way;
}

abstract final class Choices {
  /// The machine spot of the Loomworks: the one picked works as if it had
  /// [machineLevels] more levels.
  static const String works = 'works';
  static const int machineLevels = 4;

  static const _machines = [
    PlotChoice(
      id: 'polisher',
      name: 'Polisher',
      line: 'Every dream is worth more while the belt runs.',
      way: PlayWay.wakeful,
    ),
    PlotChoice(
      id: 'bottler',
      name: 'Bottler',
      line: 'The Post carries more dreams each round.',
      way: PlayWay.steady,
    ),
    PlotChoice(
      id: 'ribboner',
      name: 'Ribboner',
      line: 'Ties helper cards onto dreams as they pass.',
      way: PlayWay.curious,
    ),
  ];

  /// What can stand on the plot of building [id]; empty = no choice there.
  static List<PlotChoice> of(String id) => _all[id] ?? const [];

  static final Map<String, List<PlotChoice>> _all = {
    works: _machines,
    for (final v in Venues.all)
      if (v.choices.isNotEmpty)
        Roster.venueId(v.id): [
          for (final c in v.choices)
            PlotChoice(id: c.pick, name: c.pickName, line: c.line, way: c.way),
        ],
  };

  static Machine machineOf(String pick) =>
      Machine.values.asNameMap()[pick] ?? Machine.polisher;

  /// Seconds a rebuild takes; one a day is free, then [rebuildGems].
  static const double rebuildSeconds = 120;
  static const int rebuildGems = 30;
}
