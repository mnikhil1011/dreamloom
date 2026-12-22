import 'dart:math' as math;

import '../../config/companions.dart';
import '../../config/moon_tree.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'perks.dart';
import 'seeded.dart';

/// What woke in the Nook, for the reveal.
class HatchResult {
  const HatchResult(this.state, this.woke, {this.duplicates = 0});

  final GameState state;

  /// Companion ids that woke (repeats included), in order.
  final List<String> woke;

  /// How many of them were repeats (turned into feed).
  final int duplicates;
}

/// Companions: tamed nightmares wake in the Companion Nook as dream pets,
/// friendly ghosts or (rarely) guardians; active companions give their
/// perks (through Perks), growing as they are fed. All optional.
abstract final class CompanionRules {
  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  /// Active slots: one, plus the Moon Tree's.
  static int slots(GameState s) =>
      Companions.baseSlots +
      Perks.value(s, PerkEffect.companionSlots).round().clamp(0, 1);

  /// Tamed nightmares ready to wake now.
  static int ready(GameState s, DateTime now) =>
      s.companions.nook.where((t) => t <= _ms(now)).length;

  /// The companion the [n]th tamed nightmare becomes: seeded by the
  /// install, the same on every device.
  static CompanionDef pick(GameState s, int n) {
    final seed = Seeded.hash(n, s.installMs ~/ 1000, 41);
    final roll = Seeded.unit(seed, 1);
    var acc = 0.0;
    var family = CompanionFamily.pet;
    for (final e in Companions.odds.entries) {
      acc += e.value;
      if (roll < acc) {
        family = e.key;
        break;
      }
    }
    final pool = [
      for (final c in Companions.all)
        if (c.family == family) c,
    ];
    return pool[Seeded.below(pool.length, seed, 2)];
  }

  /// Wakes every tamed nightmare whose night is over. Repeats feed the
  /// companion already owned (or become essence at max level). The first
  /// companion is made active.
  static HatchResult hatch(GameState s, DateTime now) {
    final ms = _ms(now);
    final c = s.companions;
    final waking = c.nook.where((t) => t <= ms).length;
    if (waking == 0) return HatchResult(s, const []);
    final levels = Map<String, int>.of(c.levels);
    var essence = c.essence;
    var n = c.hatched;
    var dups = 0;
    final woke = <String>[];
    for (var k = 0; k < waking; k++) {
      final def = pick(s, n++);
      woke.add(def.id);
      final l = levels[def.id] ?? 0;
      if (l == 0) {
        levels[def.id] = 1;
      } else {
        dups++;
        if (l < Companions.maxLevel) {
          levels[def.id] = math.min(
            Companions.maxLevel,
            l + Companions.duplicateLevels,
          );
        } else {
          essence += Companions.duplicateEssence;
        }
      }
    }
    final active = c.active.isEmpty && woke.isNotEmpty
        ? [woke.first]
        : c.active;
    return HatchResult(
      s.copyWith(
        companions: c.copyWith(
          levels: Map.unmodifiable(levels),
          active: List.unmodifiable(active),
          nook: List.unmodifiable([
            for (final t in c.nook)
              if (t > ms) t,
          ]),
          hatched: n,
          essence: math.min(1e12, essence),
        ),
      ),
      woke,
      duplicates: dups,
    );
  }

  /// A new night: tamed nightmares in the Nook have slept their night.
  static GameState wakeAtDawn(GameState s, DateTime now) {
    final ms = _ms(now);
    if (s.companions.nook.every((t) => t <= ms)) return s;
    return s.copyWith(
      companions: s.companions.copyWith(
        nook: List.unmodifiable([
          for (final t in s.companions.nook) math.min(t, ms),
        ]),
      ),
    );
  }

  /// Makes owned companion [id] active in [slot] (0 or 1 with the Moon
  /// Tree's second slot); swapping with the other slot if it is there.
  static GameState setActive(GameState s, String id, {int slot = 0}) {
    final c = s.companions;
    if (!c.owns(id) || slot < 0 || slot >= slots(s)) return s;
    final active = List<String>.of(c.active);
    if (slot < active.length && active[slot] == id) return s;
    active.remove(id);
    if (slot < active.length) {
      active[slot] = id;
    } else {
      active.add(id);
    }
    return s.copyWith(
      companions: c.copyWith(active: List.unmodifiable(active)),
    );
  }

  /// Sends companion [id] back to the Nook.
  static GameState rest(GameState s, String id) {
    final c = s.companions;
    if (!c.active.contains(id)) return s;
    return s.copyWith(
      companions: c.copyWith(
        active: List.unmodifiable(c.active.where((a) => a != id)),
      ),
    );
  }

  /// What feeding [id] one level costs: dreamlight for pets, nightmare
  /// essence for ghosts, both for guardians. Null at max level or not
  /// owned.
  static ({double dreamlight, double essence})? feedCost(
    GameState s,
    String id,
  ) {
    final def = Companions.byId[id];
    final l = s.companions.levelOf(id);
    if (def == null || l == 0 || l >= Companions.maxLevel) return null;
    final light = math.max(
      100.0,
      Economy.potentialIncome(s, boosted: false) * Companions.petFeedSeconds,
    );
    final ess = (Companions.ghostFeedEssence * l).toDouble();
    return switch (def.family) {
      CompanionFamily.pet => (dreamlight: light * l, essence: 0.0),
      CompanionFamily.ghost => (dreamlight: 0.0, essence: ess),
      CompanionFamily.guardian => (dreamlight: light * l * 2, essence: ess * 2),
    };
  }

  /// Feeds [id] one level.
  static GameState feed(GameState s, String id) {
    final cost = feedCost(s, id);
    if (cost == null ||
        cost.dreamlight > s.dreamlight ||
        cost.essence > s.companions.essence) {
      return s;
    }
    final c = s.companions;
    return s.copyWith(
      dreamlight: math.max(0, s.dreamlight - cost.dreamlight),
      companions: c.copyWith(
        essence: math.max(0, c.essence - cost.essence),
        levels: Map.unmodifiable({...c.levels, id: c.levelOf(id) + 1}),
      ),
    );
  }

  /// A companion's (or worker's) outfit stage from its level: 0, then a
  /// new look at 5, 10 and 25 (keepers; companions top out at 5).
  static int outfit(int level) => level >= 25
      ? 3
      : level >= 10
      ? 2
      : level >= 5
      ? 1
      : 0;
}
