import 'dart:math' as math;

import '../../config/collections.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import 'perks.dart';
import 'rewards.dart';

/// Rare dreams: every second a loom spends spinning adds to a hidden luck
/// meter; when the meter passes a seeded threshold a rare dream
/// drops (duplicates turn into shards).
abstract final class RareDreams {
  /// Average meter needed for the next drop.
  static double meanThreshold(GameState s) {
    final k = s.stats.rareDrops;
    final base = k == 0
        ? Collections.meterFirst
        : Collections.meterBase * (1 + (k - 1) * Collections.meterGrowth);
    return base / Perks.value(s, PerkEffect.rareDropMult);
  }

  /// Adds [loomSeconds] of spinning to the meter.
  static GameState addMeter(GameState s, double loomSeconds) {
    if (loomSeconds.isNaN || loomSeconds <= 0) return s;
    return s.copyWith(rareMeter: s.rareMeter + loomSeconds);
  }

  /// Draws the first threshold, and drops a dream once the meter is past
  /// it. At most one drop per call.
  static GameState tick(GameState s, RandomSource rng) {
    if (s.rareNextAt <= 0) {
      return s.copyWith(rareNextAt: _draw(s, rng));
    }
    // The very first one comes by minute 6 of play, whatever the meter.
    final first =
        s.stats.rareDrops == 0 &&
        s.stats.playSeconds >= Moments.firstDreamSeconds;
    if (s.rareMeter < s.rareNextAt && !first) return s;
    final all = lateOpen(s) ? Collections.allDreams : Collections.earlyDreams;
    final unfound = [
      for (final d in all)
        if (!s.collection.contains(d.id)) d,
    ];
    final fromUnfound =
        unfound.isNotEmpty &&
        rng.nextDouble().clamp(0.0, 1.0) < Collections.unfoundBias;
    final pool = fromUnfound ? unfound : all;
    final pick =
        pool[math.min(
          pool.length - 1,
          (rng.nextDouble().clamp(0.0, 1.0) * pool.length).floor(),
        )];
    var next = s.copyWith(
      rareMeter: math.max(0.0, s.rareMeter - s.rareNextAt),
      stats: s.stats.copyWith(rareDrops: s.stats.rareDrops + 1),
    );
    if (s.collection.contains(pick.id)) {
      next = Rewards.addShards(next, Collections.duplicateShards);
    } else {
      next = next.copyWith(collection: {...s.collection, pick.id});
    }
    // Never let a long absence bank more than one extra drop.
    final threshold = _draw(next, rng);
    return next.copyWith(
      rareNextAt: threshold,
      rareMeter: math.min(next.rareMeter, threshold),
    );
  }

  /// The chance (0 to 1) that the next rare dream is one not found yet.
  static double newShare(GameState s) {
    final all = lateOpen(s) ? Collections.allDreams : Collections.earlyDreams;
    final unfound = all.where((d) => !s.collection.contains(d.id)).length;
    if (unfound == 0) return 0;
    return Collections.unfoundBias +
        (1 - Collections.unfoundBias) * unfound / all.length;
  }

  static double _draw(GameState s, RandomSource rng) =>
      meanThreshold(s) * (0.5 + rng.nextDouble().clamp(0.0, 1.0));

  /// Whether the towns' own sets have started to drop.
  static bool lateOpen(GameState s) =>
      Collections.earlyDreams.every((d) => s.collection.contains(d.id));

  static int found(GameState s) => s.collection.length;

  static bool setComplete(GameState s, DreamSet set) =>
      set.dreams.every((d) => s.collection.contains(d.id));

  /// Dreams found in [set].
  static int foundIn(GameState s, DreamSet set) =>
      set.dreams.where((d) => s.collection.contains(d.id)).length;
}
