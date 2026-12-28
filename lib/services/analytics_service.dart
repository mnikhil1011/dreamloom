/// Analytics and crash reporting. No names, emails or other personal
/// details are ever logged (SPEC.md "Analytics events").
abstract interface class AnalyticsService {
  Future<void> logEvent(String name, [Map<String, Object> params = const {}]);
  Future<void> setUserProperty(String name, String value);

  /// Non-fatal error report (save failures, purchase errors).
  Future<void> recordError(Object error, StackTrace? stack, {String? reason});
}

/// Event names from the spec, in one place.
abstract final class Events {
  static const tutorialStep = 'tutorial_step';
  static const loomBuy = 'loom_buy';
  static const helperHire = 'helper_hire';
  static const buildStart = 'build_start';
  static const buildSkip = 'build_skip';
  static const townLevel = 'town_level';
  static const townMove = 'town_move';
  static const adOfferShown = 'ad_offer_shown';
  static const adRewardEarned = 'ad_reward_earned';
  static const adFailed = 'ad_failed';

  /// An optional offer came into view, and its reward was paid (with or
  /// without an ad): the per-placement report.
  static const offerSeen = 'offer_seen';
  static const offerTaken = 'offer_taken';
  static const offerDeclined = 'offer_declined';
  static const passClaim = 'pass_claim';
  static const nightTreat = 'night_treat';
  static const homecoming = 'homecoming';
  static const rushTask = 'rush_task';
  static const wheelSpin = 'wheel_spin';
  static const bedtime = 'bedtime';

  /// The first time a player gets somewhere (Funnel.steps), how long a
  /// stay was and what was last on screen, and the answers to questions.
  static const milestone = 'milestone';
  static const sessionEnd = 'session_end';
  static const nudgesAnswer = 'nudges_answer';
  static const guideOpen = 'guide_open';
  static const surveyAnswer = 'survey_answer';
  static const goalClaimed = 'goal_claimed';
  static const venueLevel = 'venue_level';
  static const showDone = 'show_done';
  static const surveyDeclined = 'survey_declined';
  static const reviewAsked = 'review_asked';
  static const purchaseStart = 'purchase_start';
  static const purchaseDone = 'purchase_done';
  static const purchaseFailed = 'purchase_failed';
  static const offlineCollect = 'offline_collect';
  static const dailyChestClaim = 'daily_chest_claim';
  static const inviteScreenOpen = 'invite_screen_open';
  static const inviteShared = 'invite_shared';
  static const inviteCodeApplied = 'invite_code_applied';
  static const inviteQualified = 'invite_qualified';
  static const inviteRewardClaimed = 'invite_reward_claimed';
}

class LoggedEvent {
  const LoggedEvent(this.name, this.params);

  final String name;
  final Map<String, Object> params;

  @override
  String toString() => '$name$params';
}

/// Records everything for tests.
class FakeAnalytics implements AnalyticsService {
  final events = <LoggedEvent>[];
  final userProperties = <String, String>{};
  final errors = <Object>[];

  Iterable<LoggedEvent> named(String name) =>
      events.where((e) => e.name == name);

  @override
  Future<void> logEvent(
    String name, [
    Map<String, Object> params = const {},
  ]) async => events.add(LoggedEvent(name, params));

  @override
  Future<void> setUserProperty(String name, String value) async =>
      userProperties[name] = value;

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async => errors.add(error);
}
