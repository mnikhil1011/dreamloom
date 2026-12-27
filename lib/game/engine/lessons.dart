import '../../config/stations.dart';
import '../model/game_state.dart';
import 'events.dart';
import 'moments.dart';
import 'moon_tree.dart';
import 'pipeline.dart';
import 'stations.dart';
import 'town_rules.dart';
import 'unlocks.dart';

/// Luma's lessons (Lessons.all): which are due, and marking them seen.
/// The UI keys its guided moments to the lesson ids.
abstract final class LessonRules {
  /// Whether [l]'s moment has come (seen or not).
  static bool triggered(GameState s, LessonDef l, DateTime now) =>
      switch (l.trigger) {
        LessonTrigger.unlock => UnlockRules.isOpen(s, l.id),
        LessonTrigger.keeperSkill => flowStations.any(
          (id) => StationRules.hasSkill(s, id),
        ),
        LessonTrigger.upgrades =>
          Pipeline.postOpen(s) &&
              (StationRules.canBuyLevel(s, StationId.well) ||
                  StationRules.canBuyLevel(s, StationId.post)),
        LessonTrigger.carriers =>
          (StationRules.carrierCost(s) ?? double.infinity) <= s.dreamlight,
        LessonTrigger.moments => MomentRules.visible(s, now).isNotEmpty,
        LessonTrigger.commissions => s.commissions.isNotEmpty,
        LessonTrigger.research =>
          StationRules.libraryOpen(s) &&
              StationRules.researchAvailable(s)
                  .any((r) => StationRules.canStartResearch(s, r.id)),
        LessonTrigger.townLevel => s.growth.level >= 2,
        LessonTrigger.builders => s.growth.jobs.isNotEmpty,
        LessonTrigger.moonTree => SkillRules.treeOpen(s),
        LessonTrigger.cards => s.cards.isNotEmpty,
        LessonTrigger.missions => s.missions.daily.isNotEmpty,
        LessonTrigger.rareDreams => s.collection.isNotEmpty,
        LessonTrigger.events =>
          EventRules.active(now, s) != null && UnlockRules.isOpen(s, 'works'),
        LessonTrigger.towns => TownRules.unlocked(s).length >= 2,
        LessonTrigger.shop => s.stars >= Lessons.shopStars,
      };

  /// What the town shows by itself (1.8), so Luma never stops the game for
  /// it: a card with one button, the mission on top, a thing to tap. It can
  /// still be read under "Ask Luma". She introduces new places only.
  static const shownAnyway = {
    'upgrades',
    'carriers',
    'missions',
    'keeper_skill',
    'postmaster',
    'moments',
    'lantern',
    'board',
    'commissions',
    'research',
    'cards',
    'rare_dreams',
    'events',
    'shop',
  };

  /// The first minutes' only lessons: Luma talks less, the town shows more.
  static const _first = {'well', 'loom', 'post', 'well_keeper', 'loom_helper'};

  /// Lessons about someone who already works here: hiring them taught it
  /// ("Works by itself now!"), so Luma does not explain it afterwards.
  static bool _learned(GameState s, String id) => switch (id) {
    'loom_helper' => s.looms.any((l) => l.hasHelper),
    'well_keeper' => s.well.keeper,
    _ => false,
  };

  static bool _wanted(GameState s, LessonDef l, DateTime now) {
    if (shownAnyway.contains(l.id) ||
        s.seenLessons.contains(l.id) ||
        _learned(s, l.id)) {
      return false;
    }
    final settled = s.town > 0 || UnlockRules.isOpen(s, 'works');
    return settled || _first.contains(l.id);
  }

  /// Every lesson due and not yet seen, in priority order.
  static List<LessonDef> dueAll(GameState s, DateTime now) => [
    for (final l in Lessons.all)
      if (_wanted(s, l, now) && triggered(s, l, now)) l,
  ];

  /// The lesson to show now, or null.
  static LessonDef? due(GameState s, DateTime now) {
    for (final l in Lessons.all) {
      if (_wanted(s, l, now) && triggered(s, l, now)) return l;
    }
    return null;
  }

  /// Lessons that can be read under "Ask Luma": every one seen or learned
  /// by doing, and what the town showed by itself once it is there.
  static List<LessonDef> replayable(GameState s, DateTime now) => [
    for (final l in Lessons.all)
      if (s.seenLessons.contains(l.id) ||
          _learned(s, l.id) ||
          shownAnyway.contains(l.id) && triggered(s, l, now))
        l,
  ];

  /// Marks lesson [id] seen (same state if unknown or already seen).
  static GameState markSeen(GameState s, String id) =>
      !Lessons.byId.containsKey(id) || s.seenLessons.contains(id)
      ? s
      : s.copyWith(seenLessons: {...s.seenLessons, id});
}
