import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'perks.dart';
import 'pipeline.dart';
import 'rewards.dart';
import 'seeded.dart';

/// Dream commissions: a townsperson asks for a dream from one loom.
/// Offers arrive on a timer while a slot is free; accepting starts the
/// clock; finishing in time pays shards, cards and sometimes stars.
abstract final class CommissionRules {
  static int _minutesMs(double m) => (m * 60000).round();

  /// The share of what the looms could spin that the well and the Post keep
  /// up with: a merged town has looms far ahead of them.
  static double _fed(GameState s) {
    final looms = Pipeline.loomsCapacity(s);
    return looms <= 0
        ? 1
        : math.min(1, Pipeline.flow(s, automatedOnly: false) / looms);
  }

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
    // A pinned loom that is no longer owned (another town) falls
    // back to a fresh pick.
    if (loom != null && !owned.contains(loom)) loom = null;
    loom ??= top[Seeded.below(top.length, seed, 1)];
    kind ??= Seeded.unit(seed, 2) < 0.5
        ? CommissionKind.produce
        : CommissionKind.reachLevel;
    // Levels up to the next look only: that one takes a builder's time.
    if (kind == CommissionKind.reachLevel &&
        Economy.levelsToLook(s.looms[loom].level) <
            Commissions.reachMinLevels) {
      kind = CommissionKind.produce;
    }
    final double target;
    final double minutes;
    if (kind == CommissionKind.produce) {
      minutes = Commissions.produceMinutes;
      final rate = Economy.loomRate(s, loom, boosted: false) * _fed(s);
      target = math.max(1, rate * minutes * 60 * Commissions.produceRateFactor);
    } else {
      minutes = Commissions.reachMinutes;
      final def = Economy.loomDef(s, loom);
      final level = s.looms[loom].level;
      final budget =
          Economy.potentialIncome(s, boosted: false) *
          Commissions.reachIncomeSeconds;
      final k = Economy.maxAffordable(def, level, budget);
      target =
          (level +
                  math.max(
                    Commissions.reachMinLevels,
                    math.min(k, Economy.levelsToLook(level)),
                  ))
              .toDouble();
    }
    final mult = Perks.value(s, PerkEffect.commissionRewardMult);
    final shards = math.min(
      Commissions.shardsMax,
      Commissions.shardsBase + s.growth.level ~/ Commissions.shardsLevelStep,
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

  /// [c] has waited too long and its new level can't be bought now, or its
  /// dreams hardly come: an easier one with the same present. Null while
  /// [c] is fine. A new one keeps nothing back: what was spun counts.
  static Commission? _easier(GameState s, Commission c, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if (ms - c.acceptedMs < _minutesMs(Commissions.staleMinutes)) return null;
    if (c.kind == CommissionKind.reachLevel) {
      final level = s.looms[c.loom].level;
      final cost = Economy.bulkCost(
        Economy.loomDef(s, c.loom),
        level,
        math.max(0, c.target.toInt() - level),
      );
      if (cost <= s.dreamlight) return null;
    }
    // The loom that spins the most.
    var best = c.loom;
    var most = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned) continue;
      final rate = Economy.loomRate(s, i, boosted: false);
      if (rate > most) (best, most) = (i, rate);
    }
    return Commission(
      seq: c.seq,
      town: s.town,
      loom: best,
      kind: CommissionKind.produce,
      target: math.max(1, most * _fed(s) * Commissions.easyMinutes * 60),
      durationMs: _minutesMs(Commissions.produceMinutes),
      reward: c.reward,
      acceptedMs: ms,
      progress: c.kind == CommissionKind.produce && best == c.loom
          ? c.progress
          : 0,
    );
  }

  /// Arrivals and reach-level progress. A request never runs out; one that
  /// waits too long gets easier. Same state when nothing changes.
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
    for (var i = 0; i < next.commissions.length; i++) {
      var c = next.commissions[i];
      if (c.done) continue;
      // A request counts from the moment it arrives; one for a loom that is
      // gone (a new town) asks for another dream.
      if (!c.accepted || c.town != next.town || !next.looms[c.loom].owned) {
        final begun = _begin(next, c, now);
        if (begun == null) continue;
        c = begun;
        (list ??= List.of(next.commissions))[i] = c;
      }
      if (c.kind == CommissionKind.reachLevel) {
        final level = next.looms[c.loom].level.toDouble();
        if (level > c.progress) {
          c = c.copyWith(progress: level);
          (list ??= List.of(next.commissions))[i] = c;
        }
      }
      if (!c.done) {
        final easier = _easier(next, c, now);
        if (easier != null) (list ??= List.of(next.commissions))[i] = easier;
      }
    }
    if (list != null) next = _replace(next, list);
    if (next.commissions.length < slots(next) && ms >= next.commissionNextMs) {
      final offer = generate(next, next.commissionSeq + 1);
      final c = offer == null ? null : _begin(next, offer, now);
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
  /// accepted produce commissions.
  static GameState addProduced(GameState s, List<double> perLoom) {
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
      final add = perLoom[c.loom];
      if (add <= 0) continue;
      list ??= List.of(s.commissions);
      list[i] = c.copyWith(progress: c.progress + add);
    }
    return list == null ? s : _replace(s, list);
  }

  static bool _valid(GameState s, int slot) =>
      slot >= 0 && slot < s.commissions.length;

  /// [offer] as it starts counting at [now]: sized to its loom as it is now.
  /// Null without a loom to ask for.
  static Commission? _begin(GameState s, Commission offer, DateTime now) {
    final same = offer.town == s.town && s.looms[offer.loom].owned;
    final fresh = generate(
      s,
      offer.seq,
      loom: same ? offer.loom : null,
      kind: same ? offer.kind : null,
    );
    final c = fresh?.copyWith(acceptedMs: now.millisecondsSinceEpoch);
    return c?.kind == CommissionKind.reachLevel
        ? c!.copyWith(progress: s.looms[c.loom].level.toDouble())
        : c;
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
}
