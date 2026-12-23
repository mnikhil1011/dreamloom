import 'dart:math' as math;

import '../../config/sleepsea.dart';
import '../model/sea_state.dart';
import 'seeded.dart';

/// What a find turns out to be.
enum FindKind { pearl, glow, dream, page, card, friend, whale, seed }

/// Something brought up (or waiting to be): [value] is the pearl's grade;
/// [id] names the dream, story or companion.
class SeaFind {
  const SeaFind(this.kind, {this.value = 0, this.id = ''});
  final FindKind kind;
  final int value;
  final String id;

  bool get rare => kind != FindKind.pearl && kind != FindKind.glow;
}

/// A find in the water. Places are in screen widths: x from 0 to 1, y
/// down from where the dive began.
class WaterFind {
  WaterFind(this.x, this.y, this.find);
  final double x;
  final double y;
  final SeaFind find;

  /// Shows until this moment of the dive (a ping lit it up).
  double litUntil = -1;
  bool taken = false;
}

/// Things that drift by and wait to be tapped.
enum DiveEventKind { school, bubble, current, chest, inkmare, whale, rescue }

class DiveEvent {
  DiveEvent(this.kind, this.at, this.seconds, this.taps, {this.id = ''});
  final DiveEventKind kind;

  /// When it comes, and how long it stays, in seconds of the dive.
  final double at;
  final double seconds;

  /// Taps it takes. The chest's are its three shells, smallest first.
  final int taps;
  final String id;

  int tapped = 0;
  bool get done => tapped >= taps;
  bool over(double t) => done || t > at + seconds;
}

/// What the Bell can do on this dive.
class DiveSetup {
  const DiveSetup({
    required this.layer,
    required this.record,
    required this.tankSeconds,
    required this.startAir,
    required this.sight,
    required this.pingReach,
    required this.pingSeconds,
    required this.clawSeconds,
    required this.hold,
    required this.luck,
    required this.seed,
    this.tide = false,
    this.starlit = false,
    this.first = false,
    this.friends = const [],
    this.dreams = const {},
    this.pages = const {},
  });

  final int layer;
  final int record;
  final double tankSeconds;

  /// Seconds of air at the start.
  final double startAir;
  final double sight;
  final double pingReach;
  final double pingSeconds;
  final double clawSeconds;
  final int hold;
  final double luck;
  final int seed;

  /// Paid for by a Dawn's tide, not by the tank.
  final bool tide;

  /// In the Starlit Deep, past the Sleeping Heart.
  final bool starlit;

  /// The very first dive: a sunken dream lies close by.
  final bool first;

  /// Companions that will meet the Bell on this dive.
  final List<String> friends;

  /// Already found, so not offered again.
  final Set<String> dreams;
  final Map<String, int> pages;
}

/// One dive (1.6): the Bell sinks, a ping lights up what is near, a tap
/// sends the claw, and the air runs down. The same seed and the same taps
/// always give the same dive.
class DiveRun {
  DiveRun(this.setup) : air = setup.startAir, layer = setup.layer {
    _makeEvents();
  }

  final DiveSetup setup;

  /// Screen widths a second, and between one find and the next.
  static const double sinkSpeed = 0.13;
  static const double spacing = 0.4;

  /// A ping's light stays this long.
  static const double litSeconds = 4;

  /// How much the odds improve by the end of a full tank.
  static const double depthLuck = 0.6;

  double time = 0;
  double air;
  double depth = 0;

  /// Rises by one when a current carries the Bell down.
  int layer;

  final List<SeaFind> held = [];
  final List<WaterFind> water = [];
  final List<DiveEvent> events = [];
  int _made = 0;

  double _pingReady = 0;

  /// The moment of the last ping, for its ring.
  double pingAt = -99;

  /// What the claw is fetching, and when it is back.
  WaterFind? reaching;
  double _clawBack = 0;

  bool over = false;
  bool ranOut = false;

  bool get canPing => !over && time >= _pingReady;
  bool get holdFull => held.length + (reaching == null ? 0 : 1) >= setup.hold;

  /// 0 to 1 on the way back of the claw.
  double get clawAt => reaching == null
      ? 0
      : 1 - ((_clawBack - time) / setup.clawSeconds).clamp(0.0, 1.0);

  /// Metres under the surface, for the gauge.
  int get metres {
    if (setup.record > 0) {
      return Sleepsea.layers.last.to +
          Sleepsea.recordMetres * (setup.record - 1) +
          (Sleepsea.recordMetres * _progress).round();
    }
    final l = place;
    return l.from + ((l.to - l.from) * _progress).round();
  }

  /// The layer it is in now.
  SeaLayer get place =>
      setup.starlit ? Sleepsea.starlit : Sleepsea.layers[layer];

  double get _progress => (time / setup.tankSeconds).clamp(0.0, 1.0);

  /// Whether the Inkmare has put the lamp out.
  bool get inked => events.any(
    (e) => e.kind == DiveEventKind.inkmare && time >= e.at && !e.over(time),
  );

  double get sight => setup.sight * (inked ? 0.35 : 1);

  /// The event on screen now, if any.
  DiveEvent? get event {
    for (final e in events) {
      if (time >= e.at && !e.over(time)) return e;
    }
    return null;
  }

  bool visible(WaterFind f) =>
      !f.taken &&
      (f.litUntil >= time ||
          _distance(f.x, f.y) <= sight ||
          identical(f, reaching));

  double _distance(double x, double y) =>
      math.sqrt(math.pow(x - 0.5, 2) + math.pow(y - depth, 2));

  void tick(double dt) {
    if (over || dt <= 0 || dt.isNaN) return;
    time += dt;
    air -= dt;
    depth += sinkSpeed * dt;
    // Three screens ahead is plenty.
    while (0.45 + _made * spacing < depth + 3) {
      _makeFind();
    }
    water.removeWhere((f) => f.y < depth - 1.5 && !identical(f, reaching));
    if (reaching != null && time >= _clawBack) {
      held.add(reaching!.find);
      reaching!.taken = true;
      reaching = null;
    }
    if (air <= 0) {
      air = 0;
      ranOut = true;
      over = true;
    }
  }

  /// Sends a ring out from the Bell. False while it recharges.
  bool ping() {
    if (!canPing) return false;
    pingAt = time;
    _pingReady = time + setup.pingSeconds;
    for (final f in water) {
      if (_distance(f.x, f.y) <= setup.pingReach) {
        f.litUntil = time + litSeconds;
      }
    }
    return true;
  }

  /// Sends the claw for [f]. False when it is busy, the hold is full or
  /// [f] can't be seen.
  bool grab(WaterFind f) {
    if (over || reaching != null || holdFull || f.taken || !visible(f)) {
      return false;
    }
    reaching = f;
    _clawBack = time + setup.clawSeconds;
    return true;
  }

  /// The visible find nearest to (x, y) within [reach].
  WaterFind? findNear(double x, double y, {double reach = 0.11}) {
    WaterFind? best;
    var bestD = reach;
    for (final f in water) {
      if (!visible(f) || identical(f, reaching)) continue;
      final d = math.sqrt(math.pow(f.x - x, 2) + math.pow(f.y - y, 2));
      if (d < bestD) {
        bestD = d;
        best = f;
      }
    }
    return best;
  }

  /// A tap on the event on screen; [part] is the shell of a chest. True
  /// when that finished it.
  bool tapEvent({int part = 0}) {
    final e = event;
    if (over || e == null) return false;
    if (e.kind == DiveEventKind.chest && part != e.tapped) {
      // The wrong shell: the lock starts again.
      e.tapped = 0;
      return false;
    }
    e.tapped++;
    if (!e.done) return false;
    switch (e.kind) {
      case DiveEventKind.school:
        held.addAll([for (var i = 0; i < 2; i++) _pearl(900 + i, 0.4)]);
      case DiveEventKind.bubble:
        air = math.min(setup.tankSeconds, air + setup.tankSeconds * 0.15);
      case DiveEventKind.current:
        if (setup.record == 0 && layer < Sleepsea.layers.length - 1) layer++;
      case DiveEventKind.chest:
        held.add(
          Seeded.unit(setup.seed, 71) < 0.4
              ? const SeaFind(FindKind.card)
              : _pearl(910, 1.5),
        );
      case DiveEventKind.inkmare:
        held.add(_pearl(920, 0.8));
      case DiveEventKind.whale:
        held.add(const SeaFind(FindKind.whale));
      case DiveEventKind.rescue:
        held.add(SeaFind(FindKind.friend, id: e.id));
    }
    return true;
  }

  /// Up again, with everything in the hold.
  void surface() {
    over = true;
  }

  /// What comes home: all of it, or with an empty tank a quarter of the
  /// pearls fewer (the plainest go first).
  List<SeaFind> haul() {
    if (!ranOut) return List.of(held);
    final pearls = [
      for (final f in held)
        if (f.kind == FindKind.pearl) f,
    ]..sort((a, b) => a.value.compareTo(b.value));
    final lost = pearls.take((pearls.length * Sleepsea.slip).floor()).toSet();
    final out = <SeaFind>[];
    final left = lost.toList();
    for (final f in held) {
      if (!left.remove(f)) out.add(f);
    }
    return out;
  }

  // ------------------------------------------------------------ the water

  void _makeFind() {
    final i = _made++;
    final s = setup.seed;
    final y = 0.45 + i * spacing + Seeded.unit(s, i, 2) * spacing * 0.6;
    var x = 0.08 + Seeded.unit(s, i, 1) * 0.84;
    // Never right behind the Bell, where nobody could tap it.
    if ((x - 0.5).abs() < 0.12) x += x < 0.5 ? -0.12 : 0.12;
    water.add(WaterFind(x, y, _roll(i)));
  }

  SeaFind _roll(int i) {
    final s = setup.seed;
    if (setup.first && i == 2) {
      return SeaFind(FindKind.dream, id: Sleepsea.dreams.first.id);
    }
    final r = Seeded.unit(s, i, 3);
    if (r < 0.10) return const SeaFind(FindKind.glow);
    if (setup.starlit && r < 0.10 + Sleepsea.starlitSeeds) {
      return const SeaFind(FindKind.seed);
    }
    if (r > 0.965) {
      final open = [
        for (final d in Sleepsea.dreams)
          if (d.layer <= layer &&
              !setup.dreams.contains(d.id) &&
              !_offered(FindKind.dream, d.id))
            d,
      ];
      if (open.isNotEmpty) {
        return SeaFind(
          FindKind.dream,
          id: open[Seeded.below(open.length, s, i, 4)].id,
        );
      }
    } else if (r > 0.925) {
      final open = [
        for (final t in Sleepsea.stories)
          if (t.layer <= layer &&
              (setup.pages[t.id] ?? 0) != 31 &&
              !_offered(FindKind.page, t.id))
            t,
      ];
      if (open.isNotEmpty) {
        return SeaFind(
          FindKind.page,
          id: open[Seeded.below(open.length, s, i, 4)].id,
        );
      }
    }
    return _pearl(i, 0);
  }

  bool _offered(FindKind kind, String id) =>
      water.any((f) => f.find.kind == kind && f.find.id == id) ||
      held.any((f) => f.kind == kind && f.id == id);

  SeaFind _pearl(int i, double extra) => SeaFind(
    FindKind.pearl,
    value: pickGrade(
      layer,
      setup.luck + extra + depthLuck * _progress,
      Seeded.unit(setup.seed, i, 5),
    ),
  );

  static int pickGrade(int layer, double luck, double roll) {
    final odds = Sleepsea.gradeOdds(layer, luck);
    var left = roll;
    for (var g = 0; g < odds.length; g++) {
      left -= odds[g];
      if (left < 0) return g;
    }
    return layer;
  }

  void _makeEvents() {
    final s = setup.seed;
    var at = 11.0;
    if (setup.friends.isNotEmpty) {
      events.add(
        DiveEvent(DiveEventKind.rescue, 14, 14, 4, id: setup.friends.first),
      );
      at = 32;
    }
    for (var i = 0; at < 420; i++) {
      final r = Seeded.unit(s, i, 31);
      final l = setup.layer;
      final kind = switch (r) {
        < 0.30 => DiveEventKind.bubble,
        < 0.55 => DiveEventKind.school,
        < 0.72 => DiveEventKind.chest,
        < 0.82 => l >= 4 ? DiveEventKind.current : DiveEventKind.bubble,
        < 0.92 => l >= 4 ? DiveEventKind.inkmare : DiveEventKind.school,
        _ => l >= 2 ? DiveEventKind.whale : DiveEventKind.school,
      };
      final e = switch (kind) {
        DiveEventKind.bubble => DiveEvent(kind, at, 8, 1),
        DiveEventKind.school => DiveEvent(kind, at, 9, 3),
        DiveEventKind.chest => DiveEvent(kind, at, 12, 3),
        DiveEventKind.current => DiveEvent(kind, at, 8, 1),
        DiveEventKind.inkmare => DiveEvent(kind, at, 14, 5),
        DiveEventKind.whale => DiveEvent(kind, at, 10, 1),
        DiveEventKind.rescue => DiveEvent(kind, at, 14, 4),
      };
      events.add(e);
      at += e.seconds + 9 + 10 * Seeded.unit(s, i, 32);
    }
  }
}

/// The Bell's abilities now, from the save.
DiveSetup diveSetup(
  SeaState s, {
  required int layer,
  required int seed,
  required bool tide,
  bool starlit = false,
  int record = 0,
}) {
  int lv(SeaUpgrade u) => s.level(u);
  double friend(int i) {
    final c = Sleepsea.companions[i];
    return 1 + c.step * (s.companions[c.id] ?? 0);
  }

  final tank = Sleepsea.airSeconds(lv(SeaUpgrade.air)) * friend(0);
  return DiveSetup(
    layer: layer,
    record: record,
    tankSeconds: tank,
    startAir: tide ? tank : tank * s.air,
    sight:
        Sleepsea.sight(lv(SeaUpgrade.lamp)) * friend(1) +
        Sleepsea.starlightSight * s.starlight,
    pingReach: Sleepsea.pingReach(lv(SeaUpgrade.sonar)),
    pingSeconds: Sleepsea.pingSeconds(lv(SeaUpgrade.sonar)),
    clawSeconds: Sleepsea.clawSeconds(lv(SeaUpgrade.claw)),
    hold: Sleepsea.holdSize(lv(SeaUpgrade.hold)),
    luck:
        Sleepsea.lampLuck(lv(SeaUpgrade.lamp)) +
        (friend(2) - 1) +
        Sleepsea.starlightLuck * s.starlight +
        math.min(0.8, record * 0.04),
    seed: seed,
    tide: tide,
    starlit: starlit,
    first: s.dives == 0,
    friends: _friendsDue(s, layer, seed),
    dreams: s.dreams,
    pages: s.pages,
  );
}

List<String> _friendsDue(SeaState s, int layer, int seed) {
  for (final (i, c) in Sleepsea.companions.indexed) {
    if (layer < c.layer) continue;
    final lv = s.companions[c.id] ?? 0;
    if (lv >= Sleepsea.companionMax) continue;
    // Dives counted in the layer it lives in, or any once past it.
    final enough =
        lv == 0 &&
        (s.reached > c.layer ||
            s.reached == c.layer && s.layerDives + 1 >= c.sureAfterDives);
    if (enough || (s.dives > 1 && Seeded.unit(seed, i, 61) < 0.07)) {
      return [c.id];
    }
  }
  return const [];
}
