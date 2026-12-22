import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'perks.dart';
import 'rewards.dart';
import 'seeded.dart';

/// Dream commissions: a townsperson asks for a dream from one loom.
/// Offers arrive on a timer while a slot is free; accepting starts the
/// clock; finishing in time pays shards, cards and sometimes stars.
abstract final class CommissionRules {
  static int _minutesMs(double m) => (m * 60000).round();

  static int slots(GameState s) =>
      Commissions.baseSlots +
      Perks.value(s, PerkEffect.commissionSlotAdd).round();

  /// Builds commission number [seq] for the current night, or null when
  /// no loom is owned yet. Targets are sized from the loom as it is now.
  /// [loom] and [kind] pin an offer's choice when it is re-sized on accept.
  static Commission? generate(
    GameState s,
    int seq, {
    int? loom,
    CommissionKind? kind,
  }) {
    final owned = [
      for (var i = 0; i < s.looms.length; i++)
        if (s.looms[i].owned) i,
    ];
    if (owned.isEmpty) return null;
    final seed = Seeded.hash(seq, s.installMs ~/ 1000);
    // Favour the newer looms: pick from the top half of owned looms.
    final top = owned.sublist(owned.length ~/ 2);
    // A pinned loom that is no longer owned (a Dawn reset the board) falls
    // back to a fresh pick.
    if (loom != null && !owned.contains(loom)) loom = null;
    loom ??= top[Seeded.below(top.length, seed, 1)];
    kind ??= Seeded.unit(seed, 2) < 0.5
        ? CommissionKind.produce
        : CommissionKind.reachLevel;
    final double target;
    final double minutes;
    if (kind == CommissionKind.produce) {
      minutes = Commissions.produceMinutes;
      final rate = Economy.loomRate(s, loom, boosted: false);
      target = math.max(1, rate * minutes * 60 * Commissions.produceRateFactor);
    } else {
      minutes = Commissions.reachMinutes;
      final def = Economy.loomDef(s, loom);
      final level = s.looms[loom].level;
      final budget =
          Economy.potentialIncome(s, boosted: false) *
          Commissions.reachIncomeSeconds;
      final k = Economy.maxAffordable(def, level, budget);
      target = (level + math.max(Commissions.reachMinLevels, k)).toDouble();
    }
    final mult = Perks.value(s, PerkEffect.commissionRewardMult);
    final shards = math.min(
      Commissions.shardsMax,
      Commissions.shardsBase + s.dawnCount ~/ Commissions.shardsDawnStep,
    );
    final roll = Seeded.unit(seed, 3);
    var rarity = Rarity.common;
    var acc = 0.0;
    for (final r in Rarity.values) {
      acc += Commissions.cardOdds[r.index];
      if (roll < acc) {
        rarity = r;
        break;
      }
    }
    final stars = seq % Commissions.starsEvery == 0 ? Commissions.stars : 0;
    return Commission(
      seq: seq,
      town: s.town,
      loom: loom,
      kind: kind,
      target: target,
      durationMs: _minutesMs(minutes),
      reward: Reward(
        shards: (shards * mult).round(),
        stars: (stars * mult).round(),
        cards:
            Commissions.cards + Perks.value(s, PerkEffect.cardDropAdd).round(),
        cardRarity: rarity,
      ),
    );
  }

  static GameState _replace(GameState s, List<Commission> list) =>
      s.copyWith(commissions: List.unmodifiable(list));

  /// Arrivals, expiry and reach-level progress. Same state when nothing
  /// changes.
  static GameState tick(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    var next = s;
    final arrivalMs = _minutesMs(Commissions.arrivalMinutes);
    // Schedule the first arrival; repair a schedule a clock jump broke.
    if (next.commissionNextMs == 0) {
      next = next.copyWith(
        commissionNextMs: ms + _minutesMs(Commissions.firstArrivalMinutes),
      );
    } else if (next.commissionNextMs - ms > arrivalMs) {
      next = next.copyWith(commissionNextMs: ms + arrivalMs);
    }
    List<Commission>? list;
    var freed = false;
    for (var i = 0; i < next.commissions.length; i++) {
      final c = next.commissions[i];
      if (!c.accepted || c.done) continue;
      if (c.kind == CommissionKind.reachLevel && c.town == next.town) {
        final level = next.looms[c.loom].level.toDouble();
        if (level > c.progress) {
          list ??= List.of(next.commissions);
          list[i] = c.copyWith(progress: level);
          if (level >= c.target) continue;
        }
      }
      if (ms >= c.deadlineMs) {
        list ??= List.of(next.commissions);
        list[i] = c.copyWith(acceptedMs: -1);
        freed = true;
      }
    }
    if (list != null) {
      final kept = [
        for (final c in list)
          if (c.acceptedMs >= 0) c,
      ];
      next = _replace(next, kept);
      if (freed) next = next.copyWith(commissionNextMs: ms + arrivalMs);
    }
    if (next.commissions.length < slots(next) && ms >= next.commissionNextMs) {
      final c = generate(next, next.commissionSeq + 1);
      if (c != null) {
        next = _replace(next, [...next.commissions, c]).copyWith(
          commissionSeq: next.commissionSeq + 1,
          commissionNextMs: ms + arrivalMs,
        );
      }
    }
    return next;
  }

  /// Adds dreamlight produced by each loom of the current town to
  /// accepted produce commissions. [fraction] scales it per commission
  /// (offline time after a deadline doesn't count).
  static GameState addProduced(
    GameState s,
    List<double> perLoom, {
    double Function(Commission c)? fraction,
  }) {
    List<Commission>? list;
    for (var i = 0; i < s.commissions.length; i++) {
      final c = s.commissions[i];
      if (!c.accepted ||
          c.done ||
          c.kind != CommissionKind.produce ||
          c.town != s.town ||
          c.loom >= perLoom.length) {
        continue;
      }
      final add = perLoom[c.loom] * (fraction?.call(c) ?? 1);
      if (add <= 0) continue;
      list ??= List.of(s.commissions);
      list[i] = c.copyWith(progress: c.progress + add);
    }
    return list == null ? s : _replace(s, list);
  }

  static bool _valid(GameState s, int slot) =>
      slot >= 0 && slot < s.commissions.length;

  /// Accepts an offer. The target is re-sized to the loom as it is now
  /// (an offer may have waited a while); the loom stays the one offered
  /// while it is owned. Refused when there is no loom.
  static GameState accept(GameState s, int slot, DateTime now) {
    if (!_valid(s, slot) || s.commissions[slot].accepted) return s;
    final offer = s.commissions[slot];
    // Keep the loom and kind the player saw; only the target is re-sized.
    // An offer from another town (before a Dawn) picks afresh.
    final same = offer.town == s.town;
    final fresh = generate(
      s,
      offer.seq,
      loom: same ? offer.loom : null,
      kind: same ? offer.kind : null,
    );
    if (fresh == null) return s;
    var c = fresh.copyWith(acceptedMs: now.millisecondsSinceEpoch);
    if (c.kind == CommissionKind.reachLevel) {
      c = c.copyWith(progress: s.looms[c.loom].level.toDouble());
    }
    return _replace(s, List.of(s.commissions)..[slot] = c);
  }

  /// Declines an offer (or gives up an accepted one). The slot refills
  /// after a short cooldown.
  static GameState decline(GameState s, int slot, DateTime now) {
    if (!_valid(s, slot) || s.commissions[slot].done) return s;
    return _replace(s, List.of(s.commissions)..removeAt(slot)).copyWith(
      commissionNextMs:
          now.millisecondsSinceEpoch +
          _minutesMs(Commissions.declineCooldownMinutes),
    );
  }

  /// Claims a finished commission's reward.
  static GameState claim(GameState s, int slot, DateTime now) {
    if (!_valid(s, slot) || !s.commissions[slot].done) return s;
    final c = s.commissions[slot];
    final freedFull = s.commissions.length >= slots(s);
    var next = _replace(s, List.of(s.commissions)..removeAt(slot)).copyWith(
      stats: s.stats.copyWith(commissionsDone: s.stats.commissionsDone + 1),
    );
    if (freedFull) {
      next = next.copyWith(
        commissionNextMs:
            now.millisecondsSinceEpoch + _minutesMs(Commissions.arrivalMinutes),
      );
    }
    return Rewards.grant(
      next,
      c.reward,
      Seeded.hash(c.seq, 9),
      cardLoom: Towns.all[c.town].looms[c.loom].id,
    );
  }

  /// Time left on an accepted commission (zero when over or not started).
  static Duration timeLeft(Commission c, DateTime now) => c.accepted
      ? Duration(
          milliseconds: math.max(0, c.deadlineMs - now.millisecondsSinceEpoch),
        )
      : Duration.zero;
}
