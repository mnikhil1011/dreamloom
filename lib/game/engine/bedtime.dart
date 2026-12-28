import 'dart:math' as math;

import '../../config/bedtime.dart';
import '../../config/content.dart';
import '../../config/roster.dart';
import '../../core/clock.dart';
import '../../core/number_format.dart';
import '../model/bedtime_state.dart';
import '../model/game_state.dart';
import 'engine.dart';
import 'seeded.dart';

/// The dream picked in the evening and opened in the morning: see [Bedtime].
abstract final class BedtimeRules {
  static bool open(GameState s) =>
      s.tutorialStep >= GameState.tutorialDone &&
      (GrowthRules.level(s) >= Bedtime.level || s.bedtime.picked >= 0);

  /// The day [now] belongs to. A night ends at [Bedtime.night], not at
  /// midnight: who tucks the town in at half past twelve opens the dream
  /// that same morning, and ten to twelve is not followed by "Good morning!".
  static int dayOf(DateTime now) =>
      localDayIndex(now.subtract(const Duration(hours: Bedtime.night)));

  static BuildGroup? favour(GameState s) => s.bedtime.today;

  static double income(GameState s) =>
      s.bedtime.today == null ? 1 : Bedtime.income;

  /// What today's dream makes of the time a building of [tab] takes.
  static double time(GameState s, BuildGroup? tab) =>
      tab != null && s.bedtime.today == tab ? 1 / Bedtime.speed : 1;

  /// The dream of last night waits to be opened.
  static bool ready(GameState s, DateTime now) =>
      open(s) && s.bedtime.dream != null && dayOf(now) > s.bedtime.picked;

  /// A dream can be picked for tonight: one a day, opened first.
  static bool canPick(GameState s, DateTime now) =>
      open(s) && s.bedtime.dream == null && dayOf(now) > s.bedtime.picked;

  /// Picked for tonight; until the morning it can still be another one.
  static bool tucked(GameState s, DateTime now) =>
      open(s) && s.bedtime.dream != null && dayOf(now) <= s.bedtime.picked;

  /// Tonight's three: kinds the town knows, those with something still to
  /// build first. The same all day long.
  static List<BuildGroup> offered(GameState s, DateTime now) {
    final day = dayOf(now);
    final known = <BuildGroup>{BuildGroup.gather, BuildGroup.weave};
    final busy = <BuildGroup>{BuildGroup.gather, BuildGroup.weave};
    final level = GrowthRules.level(s);
    for (final b in Roster.all) {
      if (GrowthRules.isBuilt(s, b.id)) known.add(b.tab);
      if (b.level <= level + 2 && !GrowthRules.isBuilt(s, b.id)) {
        known.add(b.tab);
        busy.add(b.tab);
      }
    }
    int order(BuildGroup t) => Seeded.hash(
      Seeded.hash(s.installMs & 0x7FFFFFFF, 2207),
      day * 8 + t.index,
    );
    // A small town dreams of what it will have one day.
    for (final t in BuildGroup.values) {
      if (known.length < Bedtime.choices) known.add(t);
    }
    final all = known.toList()
      ..sort((a, b) {
        final first = (busy.contains(b) ? 1 : 0) - (busy.contains(a) ? 1 : 0);
        return first != 0 ? first : order(a).compareTo(order(b));
      });
    final three = all.take(Bedtime.choices).toList();
    // The one already picked stays among them, whatever was built since.
    final picked = s.bedtime.dream;
    if (picked != null && !three.contains(picked)) three.last = picked;
    return three..sort((a, b) => a.index.compareTo(b.index));
  }

  static GameState pick(GameState s, BuildGroup dream, DateTime now) {
    if (!canPick(s, now) && !tucked(s, now)) return s;
    if (s.bedtime.dream == dream || !offered(s, now).contains(dream)) return s;
    final b = s.bedtime;
    return s.copyWith(
      bedtime: BedtimeState(
        dream: dream,
        picked: dayOf(now),
        today: b.today,
        day: b.day,
        cards: b.cards,
      ),
    );
  }

  /// Dreamlight found in a dream opened now.
  static double found(GameState s, DateTime now) =>
      clampValue(Engine.rewardIncome(s, now) * Bedtime.minutes * 60);

  /// Up to three buildings of the dream's kind for the postcard, the newest
  /// ones, or whatever stands in the town.
  static List<String> _places(GameState s, BuildGroup dream) {
    final built = [
      for (final b in Roster.all)
        if (GrowthRules.isBuilt(s, b.id)) b,
    ];
    final own = built.where((b) => b.tab == dream);
    final rest = built.where((b) => b.tab != dream);
    return [
      for (final b in [
        ...own.toList().reversed,
        ...rest.toList().reversed,
      ].take(3))
        b.id,
    ];
  }

  /// Opens last night's dream: what was found, the postcard, and its day.
  static GameState wake(GameState s, DateTime now) {
    if (!ready(s, now)) return s;
    final b = s.bedtime;
    final dream = b.dream!;
    final today = dayOf(now);
    final next = Engine.addEarnings(s, found(s, now));
    const post = 'venue_post2';
    final office =
        GrowthRules.isBuilt(s, post) &&
        GrowthRules.pickOf(s, post)?.id == 'cards';
    final cards = [
      ...b.cards,
      Postcard(
        day: today,
        dream: dream,
        town: GrowthRules.level(s),
        places: _places(s, dream),
        framed: office,
      ),
    ];
    return Rewards.grant(
      next.copyWith(
        bedtime: BedtimeState(
          picked: b.picked,
          today: dream,
          day: today,
          cards: List.unmodifiable(
            cards.sublist(math.max(0, cards.length - Bedtime.album)),
          ),
        ),
      ),
      const Reward(shards: Bedtime.shards),
      Seeded.hash(s.installMs & 0x7FFFFFFF, today),
    );
  }

  /// The day of a dream ends as the next morning begins ([dayOf]). Days
  /// noted while the phone's clock was ahead count from today.
  static GameState tick(GameState s, DateTime now) {
    final b = s.bedtime;
    if (b.picked < 0) return s;
    final today = dayOf(now);
    final over = b.today != null && b.day < today;
    if (!over && b.picked <= today && b.day <= today) return s;
    return s.copyWith(
      bedtime: BedtimeState(
        dream: b.dream,
        picked: math.min(b.picked, today),
        today: over ? null : b.today,
        day: math.min(b.day, today),
        cards: b.cards,
      ),
    );
  }
}
