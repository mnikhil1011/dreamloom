/// Saved state of the Hourglass Dunes (1.6). Dawn never resets it.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../config/dunes.dart';
import 'content_state.dart';

/// What caravans bring: glimmer sand, sleep sand, and how many loads.
class DuneLoad {
  const DuneLoad({
    this.sand = 0,
    this.sleep = 0,
    this.loads = 0,
    this.mixed = 0,
    this.goods = const {},
  });
  final double sand;
  final int sleep;
  final int loads;

  /// Loads of two different goods.
  final int mixed;

  /// How many stops of each good (what contracts count).
  final Map<Good, int> goods;

  static const none = DuneLoad();

  DuneLoad operator +(DuneLoad o) => DuneLoad(
    sand: sand + o.sand,
    sleep: sleep + o.sleep,
    loads: loads + o.loads,
    mixed: mixed + o.mixed,
    goods: Map.unmodifiable({
      for (final g in Good.values)
        if ((goods[g] ?? 0) + (o.goods[g] ?? 0) > 0)
          g: (goods[g] ?? 0) + (o.goods[g] ?? 0),
    }),
  );

  Map<String, Object?> toJson() => {
    'sand': sand,
    'sleep': sleep,
    'loads': loads,
    'mixed': mixed,
    'goods': {
      for (final g in Good.values)
        if ((goods[g] ?? 0) > 0) g.name: goods[g],
    },
  };

  static DuneLoad fromJson(Object? v) {
    final m = readMap(v);
    final goods = readMap(m['goods']);
    return DuneLoad(
      sand: readAmount(m['sand']),
      sleep: readCount(m['sleep']),
      loads: readCount(m['loads']),
      mixed: readCount(m['mixed']),
      goods: Map.unmodifiable({
        for (final g in Good.values)
          if (readCount(goods[g.name]) > 0) g: readCount(goods[g.name]),
      }),
    );
  }
}

/// One caravan: at the market ([tripMs] 0), or on the road.
class Caravan {
  const Caravan({
    this.a,
    this.b,
    this.startMs = 0,
    this.tripMs = 0,
    this.load = DuneLoad.none,
    this.yard = DuneLoad.none,
  });

  /// Its route, kept for the next time.
  final int? a;
  final int? b;

  final int startMs;
  final int tripMs;

  /// What it carries on this trip.
  final DuneLoad load;

  /// What its master has put in the yard, still to be sold.
  final DuneLoad yard;

  bool get out => tripMs > 0;
  int get endMs => startMs + tripMs;
  bool get hasRoute => a != null && b != null;

  static const idle = Caravan();

  Caravan copyWith({
    int? a,
    int? b,
    int? startMs,
    int? tripMs,
    DuneLoad? load,
    DuneLoad? yard,
  }) => Caravan(
    a: a ?? this.a,
    b: b ?? this.b,
    startMs: startMs ?? this.startMs,
    tripMs: tripMs ?? this.tripMs,
    load: load ?? this.load,
    yard: yard ?? this.yard,
  );

  Map<String, Object?> toJson() => {
    'a': a,
    'b': b,
    'startMs': startMs,
    'tripMs': tripMs,
    'load': load.toJson(),
    'yard': yard.toJson(),
  };

  static Caravan fromJson(Object? v) {
    if (v is! Map) return idle;
    final m = v.cast<String, Object?>();
    final a = readInt(m['a'], -1);
    final b = readInt(m['b'], -1);
    if (!Dunes.isSpring(a) || !Dunes.isSpring(b) || a == b) return idle;
    return Caravan(
      a: a,
      b: b,
      startMs: readCount(m['startMs']),
      tripMs: readIntIn(m['tripMs'], 0, 24 * 3600000),
      load: DuneLoad.fromJson(m['load']),
      yard: DuneLoad.fromJson(m['yard']),
    );
  }
}

/// An order on the market's board.
class DuneContract {
  const DuneContract({
    required this.seq,
    required this.good,
    required this.need,
    required this.startMs,
    this.have = 0,
  });
  final int seq;
  final Good good;
  final int need;
  final int startMs;
  final int have;

  bool get done => have >= need;

  DuneContract withHave(int n) => DuneContract(
    seq: seq,
    good: good,
    need: need,
    startMs: startMs,
    have: math.min(need, n),
  );

  Map<String, Object?> toJson() => {
    'seq': seq,
    'good': good.name,
    'need': need,
    'startMs': startMs,
    'have': have,
  };

  static DuneContract? fromJson(Object? v) {
    if (v is! Map) return null;
    final m = v.cast<String, Object?>();
    final good = Good.values.asNameMap()[readString(m['good'])];
    if (good == null || good == Good.sleep) return null;
    final need = readIntIn(m['need'], 1, 99);
    return DuneContract(
      seq: readCount(m['seq']),
      good: good,
      need: need,
      startMs: readCount(m['startMs']),
      have: readIntIn(m['have'], 0, need),
    );
  }
}

class DunesState {
  const DunesState({
    this.startedMs = 0,
    this.sand = 0,
    this.lifetimeSand = 0,
    this.sleep = 0,
    this.lifetimeSleep = 0,
    this.opened = const {},
    this.emptied = const {},
    this.caravans = const [],
    this.levels = const {},
    this.sleepers = 0,
    this.bank = 0,
    this.flips = 0,
    this.contracts = const [],
    this.contractSeq = 0,
    this.contractsDone = 0,
    this.week = 0,
    this.weekHave = 0,
    this.weekPaid = false,
    this.letters = 0,
    this.loads = 0,
    this.handTrips = 0,
    this.mixed = 0,
    this.finds = 0,
    this.stormSeen = 0,
    this.cratesUsed = 0,
    this.crateMs = 0,
    this.awake = false,
    this.wishes = 0,
    this.goal = 0,
  });

  /// When the player first arrived; 0 before that.
  final int startedMs;

  /// Glimmer sand.
  final double sand;
  final double lifetimeSand;

  /// Bags of sleep sand.
  final int sleep;
  final int lifetimeSleep;

  final Set<int> opened;

  /// When each oasis was last loaded from.
  final Map<int, int> emptied;

  final List<Caravan> caravans;
  final Map<DuneUpgrade, int> levels;

  /// Sleep sand spread over the town (the sea and the garden keep their
  /// own share).
  final int sleepers;

  /// Minutes in the Great Hourglass.
  final double bank;
  final int flips;

  final List<DuneContract?> contracts;
  final int contractSeq;
  final int contractsDone;

  /// Grain's request of the week: which week, how far, and paid.
  final int week;
  final int weekHave;
  final bool weekPaid;

  /// Weekly requests ever finished; the first ones bring clues.
  final int letters;

  final int loads;
  final int handTrips;
  final int mixed;

  /// Things dug up after storms, and the last storm looked at (1 = first).
  final int finds;
  final int stormSeen;

  /// Crates of dreams loaded, and when the last one was set aside.
  final int cratesUsed;
  final int crateMs;

  /// The Sandman is awake.
  final bool awake;
  final int wishes;

  /// The next goal (see DuneGoals).
  final int goal;

  int level(DuneUpgrade u) => levels[u] ?? 0;

  DunesState copyWith({
    int? startedMs,
    double? sand,
    double? lifetimeSand,
    int? sleep,
    int? lifetimeSleep,
    Set<int>? opened,
    Map<int, int>? emptied,
    List<Caravan>? caravans,
    Map<DuneUpgrade, int>? levels,
    int? sleepers,
    double? bank,
    int? flips,
    List<DuneContract?>? contracts,
    int? contractSeq,
    int? contractsDone,
    int? week,
    int? weekHave,
    bool? weekPaid,
    int? letters,
    int? loads,
    int? handTrips,
    int? mixed,
    int? finds,
    int? stormSeen,
    int? cratesUsed,
    int? crateMs,
    bool? awake,
    int? wishes,
    int? goal,
  }) => DunesState(
    startedMs: startedMs ?? this.startedMs,
    sand: sand ?? this.sand,
    lifetimeSand: lifetimeSand ?? this.lifetimeSand,
    sleep: sleep ?? this.sleep,
    lifetimeSleep: lifetimeSleep ?? this.lifetimeSleep,
    opened: opened ?? this.opened,
    emptied: emptied ?? this.emptied,
    caravans: caravans ?? this.caravans,
    levels: levels ?? this.levels,
    sleepers: sleepers ?? this.sleepers,
    bank: bank ?? this.bank,
    flips: flips ?? this.flips,
    contracts: contracts ?? this.contracts,
    contractSeq: contractSeq ?? this.contractSeq,
    contractsDone: contractsDone ?? this.contractsDone,
    week: week ?? this.week,
    weekHave: weekHave ?? this.weekHave,
    weekPaid: weekPaid ?? this.weekPaid,
    letters: letters ?? this.letters,
    loads: loads ?? this.loads,
    handTrips: handTrips ?? this.handTrips,
    mixed: mixed ?? this.mixed,
    finds: finds ?? this.finds,
    stormSeen: stormSeen ?? this.stormSeen,
    cratesUsed: cratesUsed ?? this.cratesUsed,
    crateMs: crateMs ?? this.crateMs,
    awake: awake ?? this.awake,
    wishes: wishes ?? this.wishes,
    goal: goal ?? this.goal,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DunesState &&
          other.startedMs == startedMs &&
          other.bank == bank &&
          other.loads == loads &&
          jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => Object.hash(startedMs, sand, sleep, loads, handTrips);

  Map<String, Object?> toJson() => {
    'startedMs': startedMs,
    'sand': sand,
    'lifetimeSand': lifetimeSand,
    'sleep': sleep,
    'lifetimeSleep': lifetimeSleep,
    'opened': opened.toList()..sort(),
    'emptied': {
      for (final o in emptied.keys.toList()..sort()) '$o': emptied[o],
    },
    'caravans': [for (final c in caravans) c.toJson()],
    'levels': {
      for (final u in DuneUpgrade.values)
        if (level(u) > 0) u.name: level(u),
    },
    'sleepers': sleepers,
    'bank': bank,
    'flips': flips,
    'contracts': [for (final c in contracts) c?.toJson()],
    'contractSeq': contractSeq,
    'contractsDone': contractsDone,
    'week': week,
    'weekHave': weekHave,
    'weekPaid': weekPaid,
    'letters': letters,
    'loads': loads,
    'handTrips': handTrips,
    'mixed': mixed,
    'finds': finds,
    'stormSeen': stormSeen,
    'cratesUsed': cratesUsed,
    'crateMs': crateMs,
    'awake': awake,
    'wishes': wishes,
    'goal': goal,
  };

  /// Anything damaged or out of range falls back to a safe value.
  factory DunesState.fromJson(Map<String, Object?> json) {
    final started = readCount(json['startedMs']);
    if (started == 0) return const DunesState();
    final rawLevels = readMap(json['levels']);
    final levels = <DuneUpgrade, int>{
      for (final u in DuneUpgrade.values)
        if (readIntIn(rawLevels[u.name], 0, Dunes.upgrades[u]!.max) > 0)
          u: readIntIn(rawLevels[u.name], 0, Dunes.upgrades[u]!.max),
    };
    final rawOpened = json['opened'];
    final opened = Set<int>.unmodifiable({
      ...Dunes.starters,
      if (rawOpened is List)
        for (final o in rawOpened)
          if (Dunes.isSpring(readInt(o, -1))) readInt(o, -1),
    });
    final emptied = readMap(json['emptied']);
    final rawCaravans = json['caravans'];
    final rawContracts = json['contracts'];
    return DunesState(
      startedMs: started,
      sand: readAmount(json['sand']),
      lifetimeSand: readAmount(json['lifetimeSand']),
      sleep: readCount(json['sleep']),
      lifetimeSleep: readCount(json['lifetimeSleep']),
      opened: opened,
      emptied: Map.unmodifiable({
        for (final o in opened)
          if (readCount(emptied['$o']) > 0) o: readCount(emptied['$o']),
      }),
      // As many caravans as were bought, on roads that exist.
      caravans: List.unmodifiable([
        for (
          var i = 0;
          i < Dunes.caravansAt(levels[DuneUpgrade.caravans] ?? 0);
          i++
        )
          rawCaravans is List && i < rawCaravans.length
              ? _known(Caravan.fromJson(rawCaravans[i]), opened)
              : Caravan.idle,
      ]),
      levels: Map.unmodifiable(levels),
      sleepers: readIntIn(json['sleepers'], 0, Dunes.lulls[Lull.town]!.max),
      bank: math.min(
        readAmount(json['bank']),
        Dunes.bankAt(levels[DuneUpgrade.hourglass] ?? 0).toDouble(),
      ),
      flips: readCount(json['flips']),
      contracts: List.unmodifiable([
        for (var i = 0; i < Dunes.contractSlots; i++)
          rawContracts is List && i < rawContracts.length
              ? DuneContract.fromJson(rawContracts[i])
              : null,
      ]),
      contractSeq: readCount(json['contractSeq']),
      contractsDone: readCount(json['contractsDone']),
      week: readCount(json['week']),
      weekHave: readCount(json['weekHave']),
      weekPaid: readBool(json['weekPaid']),
      letters: readCount(json['letters']),
      loads: readCount(json['loads']),
      handTrips: readCount(json['handTrips']),
      mixed: readCount(json['mixed']),
      finds: readCount(json['finds']),
      stormSeen: readCount(json['stormSeen']),
      cratesUsed: readCount(json['cratesUsed']),
      crateMs: readCount(json['crateMs']),
      awake: readBool(json['awake']),
      wishes: readIntIn(json['wishes'], 0, 1000),
      goal: readCount(json['goal']),
    );
  }

  static Caravan _known(Caravan c, Set<int> opened) =>
      opened.contains(c.a) && opened.contains(c.b)
      ? c
      : Caravan(yard: c.yard + c.load);
}
