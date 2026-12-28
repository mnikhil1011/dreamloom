import '../../config/events.dart';
import '../../config/week.dart';
import 'content_state.dart';

/// One task of the Dream Rush: it counts from [baseline] to [target].
class RushTask {
  const RushTask({
    required this.id,
    required this.baseline,
    required this.target,
    this.done = false,
  });

  final String id;
  final double baseline;
  final double target;
  final bool done;

  RushTask finished() =>
      RushTask(id: id, baseline: baseline, target: target, done: true);

  Map<String, Object?> toJson() => {
    'id': id,
    'baseline': baseline,
    'target': target,
    'done': done,
  };
}

/// The week's events (2.0), config/week.dart.
class WeekState {
  const WeekState({
    this.monday = -1,
    this.tasks = const [],
    this.tickets = 0,
    this.spins = 0,
    this.sinceBig = 0,
    this.freeDay = -1,
    this.badges = const {},
    this.tiers = const {},
    this.prizes = const {},
    this.deeds = -1,
    this.last,
  });

  /// The rush below is of the week that began on this day (since 1970).
  final int monday;
  final List<RushTask> tasks;

  /// For the wheel; all spins ever, and those since the last big prize.
  final int tickets;
  final int spins;
  final int sinceBig;

  /// The day of the last free spin.
  final int freeDay;

  /// The best badge of each theme: 4 x its tier + the place in [EventBadge].
  final Map<String, int> badges;

  /// How hard each theme comes next time.
  final Map<String, int> tiers;

  /// What stands on the Festival Lawn, [Week.prizes].
  final Set<String> prizes;

  /// Deeds in the town already paid in the event's currency; -1 = none
  /// counted yet.
  final int deeds;

  /// The main event before the current one: with the clock set back it goes
  /// on where it was.
  final EventProgress? last;

  int get tasksDone => tasks.where((t) => t.done).length;

  WeekState copyWith({
    int? monday,
    List<RushTask>? tasks,
    int? tickets,
    int? spins,
    int? sinceBig,
    int? freeDay,
    Map<String, int>? badges,
    Map<String, int>? tiers,
    Set<String>? prizes,
    int? deeds,
    EventProgress? last,
  }) => WeekState(
    monday: monday ?? this.monday,
    tasks: tasks ?? this.tasks,
    tickets: tickets ?? this.tickets,
    spins: spins ?? this.spins,
    sinceBig: sinceBig ?? this.sinceBig,
    freeDay: freeDay ?? this.freeDay,
    badges: badges ?? this.badges,
    tiers: tiers ?? this.tiers,
    prizes: prizes ?? this.prizes,
    deeds: deeds ?? this.deeds,
    last: last ?? this.last,
  );

  Map<String, Object?> toJson() => {
    'monday': monday,
    'tasks': [for (final t in tasks) t.toJson()],
    'tickets': tickets,
    'spins': spins,
    'sinceBig': sinceBig,
    'freeDay': freeDay,
    'badges': badges,
    'tiers': tiers,
    'prizes': [...prizes],
    'deeds': deeds,
    'last': last?.toJson(),
  };

  static final RegExp _theme = RegExp(r'^[a-z]{3,16}$');

  factory WeekState.fromJson(Map<String, Object?> json) {
    Map<String, int> themes(Object? raw, int most) => Map.unmodifiable({
      if (raw is Map)
        for (final e in raw.entries)
          // Also of a theme that Remote Config hasn't sent yet today.
          if (e.key is String && _theme.hasMatch(e.key as String))
            e.key as String: readIntIn(e.value, 0, most),
    });
    final tasks = [
      for (final t in readMaps(json['tasks']))
        if (t['id'] is String &&
            Week.taskById.containsKey(t['id']) &&
            readAmount(t['target']) > 0)
          RushTask(
            id: t['id']! as String,
            baseline: readAmount(t['baseline']),
            target: readAmount(t['target']),
            done: readBool(t['done']),
          ),
    ];
    return WeekState(
      monday: readInt(json['monday'], -1),
      tasks: List.unmodifiable(tasks.take(Week.rush.length)),
      tickets: readIntIn(json['tickets'], 0, Week.mostTickets),
      spins: readCount(json['spins']),
      sinceBig: readIntIn(json['sinceBig'], 0, Week.sureAt - 1),
      freeDay: readInt(json['freeDay'], -1),
      badges: themes(json['badges'], 4 * GameEvents.topTier + 3),
      tiers: themes(json['tiers'], GameEvents.topTier),
      prizes: Set.unmodifiable({
        if (json['prizes'] case final List<Object?> list)
          for (final p in list)
            if (Week.prizes.containsKey(p)) p! as String,
      }),
      deeds: readInt(json['deeds'], -1),
      last: EventProgress.fromJson(json['last']),
    );
  }
}
