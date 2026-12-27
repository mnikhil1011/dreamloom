import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/goals.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'perks.dart';
import '../../core/i18n.dart';

/// What the next unlock needs, for the UI's teaser.
class UnlockProgress {
  const UnlockProgress(this.def, this.have, this.need);

  final UnlockDef def;
  final double have;
  final double need;

  /// 0 to 1.
  double get fraction =>
      need <= 0 ? 1 : (have / need).clamp(0.0, 1.0).toDouble();

  /// What is still missing, e.g. "Earn 1.2K more dreamlight".
  String get text {
    final left = math.max(0.0, need - have);
    return switch (def.need) {
      UnlockNeed.none => 'Open now',
      UnlockNeed.woven => tr('Spin {0} more dreams', [formatNumber(left)]),
      UnlockNeed.earned => tr('Earn {0} more dreamlight', [formatNumber(left)]),
      UnlockNeed.dawns => tr('Greet {0} more Dawns', [left.ceil()]),
      UnlockNeed.firstDawn => tr('Earn enough for {0} moonstones at Dawn', [
        Balance.dawnMinGain,
      ]),
    };
  }
}

/// A district of the big map with its state, for the UI.
class DistrictView {
  const DistrictView(this.def, {required this.open, this.progress});

  final DistrictDef def;
  final bool open;

  /// What opening it needs (null once open).
  final UnlockProgress? progress;
}

/// The unlock schedule (Unlocks.schedule) and the map's districts.
abstract final class UnlockRules {
  /// Progress towards [u] as (have, need).
  static (double, double) measure(GameState s, UnlockDef u) => switch (u.need) {
    UnlockNeed.none => (1, 0),
    // Dreamlight in hand counts too (it was all earned), so a state
    // given dreamlight some other way (a restored backup, a test) is
    // consistent with it.
    UnlockNeed.woven => (
      math.max(s.stats.woven, math.max(s.totalEarned, s.dreamlight)),
      u.amount,
    ),
    UnlockNeed.earned => (math.max(s.totalEarned, s.dreamlight), u.amount),
    UnlockNeed.dawns => (s.dawnCount.toDouble(), u.amount),
    UnlockNeed.firstDawn => (
      s.dawnCount >= 1
          ? 1e300
          : math.sqrt(
              s.totalEarned *
                  Perks.value(s, PerkEffect.moonstoneYieldMult) /
                  Balance.moonstoneDivisor,
            ),
      (Balance.dawnMinGain + Economy.moonstonesFromDawns(s)).toDouble(),
    ),
  };

  /// Whether the mission of the moment asks to hire [id]: then it can be
  /// hired. Its amount is only for who comes there without the missions.
  static bool _asked(GameState s, String id) {
    final n = s.venues.goal;
    if (n < 0 || n >= Goals.chain.length) return false;
    final d = Goals.chain[n];
    if (d.kind != GoalKind.keeper) return false;
    return switch (d.station) {
      StationId.well => id == 'well_keeper',
      StationId.post => id == 'postmaster',
      _ => false,
    };
  }

  /// Whether [u]'s need is met now.
  static bool met(GameState s, UnlockDef u) {
    if (_asked(s, u.id)) return true;
    if (u.need == UnlockNeed.firstDawn) {
      return s.dawnCount >= 1 || Economy.dawnGain(s) >= Balance.dawnMinGain;
    }
    final (have, need) = measure(s, u);
    return have >= need;
  }

  /// Whether unlock [id] is open: reached before (saved), or due now.
  static bool isOpen(GameState s, String id) {
    if (s.unlocked.contains(id)) return true;
    final u = Unlocks.byId[id];
    return u != null && met(s, u);
  }

  /// Records newly reached unlocks and builds their stations. Same state
  /// when nothing changed.
  static GameState update(GameState s) {
    var next = s;
    for (final u in Unlocks.schedule) {
      if (next.unlocked.contains(u.id) || !met(next, u)) continue;
      next = next.copyWith(unlocked: {...next.unlocked, u.id});
      final id = u.station;
      if (id == null || next.station(id).level > 0) continue;
      var st = next.station(id).copyWith(level: 1);
      if (id == StationId.post) {
        st = st.copyWith(carriers: Stations.startCarriers);
      } else if (id == StationId.lantern) {
        st = st.copyWith(stock: Stations.lanternBaseMax.toDouble());
      }
      next = next.withStation(id, st);
    }
    return next;
  }

  /// Unlocks not open yet, in order.
  static List<UnlockDef> pending(GameState s) => [
    for (final u in Unlocks.schedule)
      if (!isOpen(s, u.id)) u,
  ];

  /// What unlocks next and what it needs (null when everything is open).
  static UnlockProgress? next(GameState s) {
    for (final u in Unlocks.schedule) {
      if (isOpen(s, u.id)) continue;
      final (have, need) = measure(s, u);
      return UnlockProgress(u, have, need);
    }
    return null;
  }

  /// The big map's districts, open or misty, in unlock order.
  static List<DistrictView> districts(GameState s) => [
    for (final d in Districts.all)
      isOpen(s, d.unlock)
          ? DistrictView(d, open: true)
          : DistrictView(
              d,
              open: false,
              progress: () {
                final u = Unlocks.byId[d.unlock]!;
                final (have, need) = measure(s, u);
                return UnlockProgress(u, have, need);
              }(),
            ),
  ];

  /// Districts open now.
  static int openDistricts(GameState s) =>
      Districts.all.where((d) => isOpen(s, d.unlock)).length;

  /// Layers of the night lullaby: one per open district, plus one per
  /// town beyond the Village (1 to 9).
  static int musicLevel(GameState s) =>
      (openDistricts(s) + s.town).clamp(1, Districts.all.length + 2).toInt();
}
