import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'commissions.dart';
import 'dream_jar.dart';
import 'economy.dart';
import 'lucid_moments.dart';
import 'minigames.dart';
import 'pipeline.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'stargarden.dart';
import 'unlocks.dart';

/// A moment on the map, for the UI: the engine's own map moments plus
/// the nightmare and the lucid bubble, which keep their own state.
class MomentView {
  const MomentView({
    required this.seq,
    required this.kind,
    required this.district,
    required this.untilMs,
    this.target = -1,
    this.price = 0,
    this.rarity = Rarity.common,
    this.count = 1,
  });

  /// Pass to MomentRules.tap / Engine.tapMoment. The nightmare is
  /// [nightmareSeq], the lucid bubble [lucidSeq].
  final int seq;
  final MomentKind kind;
  final DistrictId district;
  final int untilMs;

  /// The slowed station (see MapMoment.target).
  final int target;
  final double price;
  final Rarity rarity;
  final int count;

  static const int nightmareSeq = -1;
  static const int lucidSeq = -2;
}

/// Map moments: falling stars (Stargazing Hill), lost sleepwalkers and
/// parades (Sleepwalk Boulevard), jammed looms (Loomworks), the merchant
/// and townsfolk (Market Square) and mist creatures (Nightmare Edge).
/// One shared, seeded timer brings a new one every 35-80 s of active play
/// while nothing else waits on the map, so they never stack. They only
/// run online: nothing appears, slows or expires while the player is
/// away.
abstract final class MomentRules {
  static const String firstStarHint = 'first-star';

  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  static int _lifeMs(MomentKind k) =>
      ((Moments.lifetimeSeconds[k] ?? 20) * 1000).round();

  static int _gapMs(GameState s, int seq) {
    final u = Seeded.unit(seq, s.installMs ~/ 1000, 61);
    return ((Moments.minGapSeconds +
                (Moments.maxGapSeconds - Moments.minGapSeconds) *
                    math.pow(u, Moments.gapSkew)) *
            1000)
        .round();
  }

  /// The district a moment kind belongs to.
  static DistrictId districtOf(MomentKind k) => switch (k) {
    MomentKind.fallingStar => DistrictId.hill,
    MomentKind.sleepwalker || MomentKind.parade => DistrictId.boulevard,
    MomentKind.jammedLoom => DistrictId.works,
    MomentKind.merchant || MomentKind.townsfolk => DistrictId.market,
    MomentKind.mist || MomentKind.nightmare => DistrictId.edge,
    MomentKind.lucid => DistrictId.square,
  };

  static bool _kindOpen(GameState s, MomentKind k) {
    final unlock = Moments.unlock[k];
    return unlock == null || UnlockRules.isOpen(s, unlock);
  }

  /// Everything waiting on the map now.
  static List<MomentView> visible(GameState s, DateTime now) {
    final ms = _ms(now);
    return [
      for (final m in s.moments.active)
        if (m.untilMs > ms)
          MomentView(
            seq: m.seq,
            kind: m.kind,
            // The first star of all falls over the square: the Hill isn't
            // open yet.
            district: m.kind == MomentKind.fallingStar && !_kindOpen(s, m.kind)
                ? DistrictId.square
                : districtOf(m.kind),
            untilMs: m.untilMs,
            target: m.target,
            price: m.price,
            rarity: Rarity.values[m.rarity],
            count: m.count,
          ),
      if (s.nightmareVisible)
        MomentView(
          seq: MomentView.nightmareSeq,
          kind: MomentKind.nightmare,
          district: DistrictId.edge,
          untilMs: ms + (s.nightmareLeft * 1000).round(),
        ),
      if (LucidMoments.visible(s, now))
        MomentView(
          seq: MomentView.lucidSeq,
          kind: MomentKind.lucid,
          district: DistrictId.square,
          untilMs: s.lucid.visibleUntilMs,
        ),
    ];
  }

  /// Kinds the shared timer may bring now.
  static List<MomentKind> eligible(GameState s) {
    final out = <MomentKind>[];
    for (final k in Moments.weights.keys) {
      if (!_kindOpen(s, k)) continue;
      switch (k) {
        case MomentKind.jammedLoom:
          if (_jamTargets(s).isEmpty) continue;
        case MomentKind.townsfolk:
          if (s.commissions.length >= CommissionRules.slots(s)) continue;
        case MomentKind.mist:
          if (_mistTargets(s).isEmpty) continue;
        default:
          break;
      }
      out.add(k);
    }
    return out;
  }

  /// Stations a jam can slow: those that run on their own.
  static List<int> _jamTargets(GameState s) => [
    if (s.well.keeper) StationId.well.index,
    for (var i = 0; i < s.looms.length; i++)
      if (s.looms[i].owned && s.looms[i].hasHelper) MapMoment.loomTarget + i,
    if (s.post.keeper) StationId.post.index,
  ];

  static List<int> _mistTargets(GameState s) => [
    StationId.well.index,
    if (Pipeline.postOpen(s)) StationId.post.index,
  ];

  /// Seconds of income a reward is sized on (as if every station ran).
  static double _income(GameState s, int ms) =>
      Economy.potentialIncome(s, boosted: ms < s.boostEndMs);

  /// Expires old moments, brings new ones and the parade, and lets the
  /// Night Usher and the Warden handle theirs. Off during the tutorial.
  /// Same state when nothing changes.
  static GameState tick(GameState s, double dt, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    final ms = _ms(now);
    var b = s.moments;
    var next = s;
    final kept = [
      for (final m in b.active)
        if (m.untilMs > ms) m,
    ];
    if (kept.length != b.active.length) {
      b = b.copyWith(active: List.unmodifiable(kept));
    }
    // Schedule; repair a schedule a clock moved back broke.
    final maxGap = (Moments.maxGapSeconds * 1000).round();
    if (b.nextMs == 0 || b.nextMs - ms > maxGap + _lifeMs(MomentKind.mist)) {
      b = b.copyWith(nextMs: ms + _gapMs(s, b.seq));
    }
    // The parade comes on its own timer once the Boulevard is open.
    if (UnlockRules.isOpen(s, 'boulevard')) {
      final blv = next.station(StationId.boulevard);
      final meter = blv.meter + dt;
      final due = meter >= Stations.paradeMinutes * 60;
      final parading = b.active.any((m) => m.kind == MomentKind.parade);
      if (due && !parading) {
        final seq = b.seq + 1;
        b = b.copyWith(
          seq: seq,
          active: List.unmodifiable([
            ...b.active,
            MapMoment(
              seq: seq,
              kind: MomentKind.parade,
              untilMs: ms + _lifeMs(MomentKind.parade),
              count: Stations.paradeFloats,
              sinceMs: ms,
            ),
          ]),
        );
      }
      next = next.withStation(
        StationId.boulevard,
        blv.copyWith(meter: due && !parading ? 0 : meter),
      );
    }
    // The scripted first star: no one misses it.
    if (!next.hintsSeen.contains(firstStarHint) &&
        next.stats.playSeconds >= Moments.firstStarSeconds &&
        !next.nightmareVisible &&
        !b.active.any((m) => m.kind != MomentKind.parade)) {
      final seq = b.seq + 1;
      b = b.copyWith(
        seq: seq,
        active: List.unmodifiable([
          ...b.active,
          MapMoment(
            seq: seq,
            kind: MomentKind.fallingStar,
            untilMs: ms + 2 * _lifeMs(MomentKind.fallingStar),
            sinceMs: ms,
          ),
        ]),
      );
      next = next.copyWith(hintsSeen: {...next.hintsSeen, firstStarHint});
    }
    if (ms >= b.nextMs) {
      final busy =
          b.active.any((m) => m.kind != MomentKind.parade) ||
          next.nightmareVisible ||
          LucidMoments.visible(next, now);
      final kinds = eligible(next);
      if (busy || kinds.isEmpty) {
        b = b.copyWith(nextMs: ms + (Moments.retrySeconds * 1000).round());
      } else {
        final seq = b.seq + 1;
        final m = _make(next, kinds, seq, ms);
        b = b.copyWith(
          seq: seq,
          nextMs: m.untilMs + _gapMs(s, seq),
          active: List.unmodifiable([...b.active, m]),
        );
      }
    }
    if (!identical(b, s.moments)) next = next.copyWith(moments: b);
    return _keepers(next, now);
  }

  static MapMoment _make(GameState s, List<MomentKind> kinds, int seq, int ms) {
    final seed = Seeded.hash(seq, s.installMs ~/ 1000, 7);
    var total = 0;
    for (final k in kinds) {
      total += Moments.weights[k]!;
    }
    var roll = Seeded.below(total, seed, 1);
    var kind = kinds.first;
    for (final k in kinds) {
      roll -= Moments.weights[k]!;
      if (roll < 0) {
        kind = k;
        break;
      }
    }
    var target = -1;
    var price = 0.0;
    var rarity = 0;
    if (kind == MomentKind.jammedLoom) {
      final t = _jamTargets(s);
      target = t[Seeded.below(t.length, seed, 2)];
    } else if (kind == MomentKind.mist) {
      final t = _mistTargets(s);
      target = t[Seeded.below(t.length, seed, 3)];
    } else if (kind == MomentKind.merchant) {
      price = clampValue(_income(s, ms) * Moments.merchantPriceSeconds);
      final r = Seeded.unit(seed, 4);
      var acc = 0.0;
      for (var i = 0; i < Moments.merchantOdds.length; i++) {
        acc += Moments.merchantOdds[i];
        if (r < acc) {
          rarity = i;
          break;
        }
      }
    }
    return MapMoment(
      seq: seq,
      kind: kind,
      untilMs: ms + _lifeMs(kind),
      target: target,
      price: price,
      rarity: rarity,
      sinceMs: ms,
    );
  }

  /// The Night Usher guides sleepwalkers and the Warden chases mist on
  /// their own, for a share of the reward.
  static GameState _keepers(GameState s, DateTime now) {
    var next = s;
    for (final m in s.moments.active) {
      if (m.kind == MomentKind.sleepwalker &&
          next.station(StationId.boulevard).keeper) {
        next = _resolve(next, m, now, share: Stations.usherShare);
      } else if (m.kind == MomentKind.mist &&
          next.station(StationId.edge).keeper) {
        next = _resolve(next, m, now, share: Stations.wardenShare);
      }
    }
    return next;
  }

  static MapMoment? _find(GameState s, int seq, int ms) {
    for (final m in s.moments.active) {
      if (m.seq == seq && m.untilMs > ms) return m;
    }
    return null;
  }

  /// Taps moment [seq] (the engine's own kinds; the Engine routes the
  /// nightmare and the lucid bubble). Refused (same state) if it is gone,
  /// or the merchant's price can't be paid.
  static GameState tap(GameState s, int seq, DateTime now) {
    final m = _find(s, seq, _ms(now));
    if (m == null) return s;
    if (m.kind == MomentKind.merchant && s.dreamlight < m.price) return s;
    return _resolve(s, m, now);
  }

  /// Waves moment [seq] away without its reward (the merchant's offer, a
  /// townsperson).
  static GameState dismiss(GameState s, int seq, DateTime now) {
    final m = _find(s, seq, _ms(now));
    if (m == null) return s;
    return _remove(s, m);
  }

  static GameState _remove(GameState s, MapMoment m) => s.copyWith(
    moments: s.moments.copyWith(
      active: List.unmodifiable([
        for (final x in s.moments.active)
          if (x.seq != m.seq) x,
      ]),
    ),
  );

  static GameState _resolve(
    GameState s,
    MapMoment m,
    DateTime now, {
    double share = 1,
  }) {
    final ms = _ms(now);
    var next = s;
    final tipMult =
        1 +
        Stations.boulevardLevelTips *
            math.max(0, next.station(StationId.boulevard).level - 1);
    switch (m.kind) {
      case MomentKind.fallingStar:
        // It leaves a seed behind for whoever has a garden to plant it in.
        next = GardenRules.fallingSeed(next, ms ~/ 1000);
        final burst = Pipeline.wellRate(next) * Moments.starSeconds;
        final cap = Pipeline.wellCap(next);
        final well = next.well;
        final room = math.max(0.0, cap - well.stock);
        next = next.withStation(
          StationId.well,
          well.copyWith(stock: math.min(cap, well.stock + burst)),
        );
        // What the full bucket cannot hold is spun at once, but never
        // faster than the looms could have spun it: a well far above its
        // looms gains nothing from a star.
        final spill = math.min(
          burst - room,
          Pipeline.loomsCapacity(next) * Moments.starSeconds,
        );
        if (spill > 0) {
          next = _earn(
            next,
            spill *
                Economy.globalMultiplier(next, boosted: ms < next.boostEndMs),
          );
        }
      case MomentKind.sleepwalker:
        next = _earn(
          next,
          _income(next, ms) * Moments.tipSeconds * tipMult * share,
        );
      case MomentKind.parade:
        next = _earn(next, _income(next, ms) * Moments.tipSeconds * tipMult);
        if (m.count > 1) {
          return DreamJarRules.addPoints(
            next.copyWith(
              moments: next.moments.copyWith(
                active: List.unmodifiable([
                  for (final x in next.moments.active)
                    x.seq == m.seq ? x.copyWith(count: m.count - 1) : x,
                ]),
              ),
              stats: next.stats.copyWith(
                momentsCaught: next.stats.momentsCaught + 1,
              ),
            ),
            1,
          );
        }
      case MomentKind.jammedLoom:
        break;
      case MomentKind.merchant:
        next = Rewards.grant(
          next.copyWith(dreamlight: math.max(0, next.dreamlight - m.price)),
          Reward(cards: 1, cardRarity: Rarity.values[m.rarity]),
          Seeded.hash(m.seq, 5),
        );
      case MomentKind.townsfolk:
        if (next.commissions.length < CommissionRules.slots(next)) {
          next = CommissionRules.tick(next.copyWith(commissionNextMs: ms), now);
        }
      case MomentKind.mist:
        final edge = math.max(1, next.station(StationId.edge).level);
        final bonus = (edge - 1) ~/ Stations.edgeLevelsPerBonus;
        final stars = m.seq % Stations.mistStarsEvery == 0 ? 1 : 0;
        next = Rewards.grant(
          next,
          Reward(
            // A shard on every other mist; a gem once in a while; Edge levels add
            // essence.
            shards: ((m.seq.isEven ? Stations.mistShards : 0) * share).ceil(),
            stars: (stars * share).floor(),
          ),
          Seeded.hash(m.seq, 6),
        );
        next = MinigameRules.addEssence(
          next,
          Stations.mistEssence * (1 + bonus / 4) * share,
        );
      case MomentKind.nightmare || MomentKind.lucid:
        return s;
    }
    next = _remove(next, m);
    next = next.copyWith(
      stats: next.stats.copyWith(momentsCaught: next.stats.momentsCaught + 1),
    );
    return DreamJarRules.addPoints(next, Moments.jarPoints);
  }

  static GameState _earn(GameState s, double amount) {
    if (amount.isNaN || amount <= 0) return s;
    return s.copyWith(
      dreamlight: clampValue(s.dreamlight + amount),
      totalEarned: clampValue(s.totalEarned + amount),
    );
  }
}
