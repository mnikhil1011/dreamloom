/// Numbers that can be changed without an update (1.6 launch): Firebase
/// Remote Config sends them, and the game uses its own when it can't be
/// reached. Each keeps to a range that can't break a save or the pacing;
/// anything else is ignored. Try values first with
/// `dart run tool/simulate_world.dart 180 --check --tune=income:1.2`.
library;

class Knob {
  Knob(this.key, this.base, this.min, this.max, this.what);

  final String key;
  final double base;
  final double min;
  final double max;

  /// For the list in store/remote_config.md.
  final String what;

  late double value = base;
}

abstract final class Tuning {
  static final Knob income = Knob(
    'income',
    1,
    0.5,
    2,
    'Times the town’s income',
  );
  static final Knob moonstones = Knob(
    'moonstones',
    1,
    0.8,
    1.5,
    'Times what counts towards moonstones (faster Dawns)',
  );
  static final Knob sea = Knob(
    'sea_income',
    1,
    0.5,
    2,
    'Times the Sleepsea’s deepglow',
  );
  static final Knob garden = Knob(
    'garden_income',
    1,
    0.5,
    2,
    'Times the Stargarden’s stardust',
  );
  static final Knob dunes = Knob(
    'dunes_income',
    1,
    0.5,
    2,
    'Times the caravans’ loads',
  );
  static final Knob offersADay = Knob(
    'offers_a_day',
    20,
    0,
    20,
    'Most optional ad offers a day (0 turns them off)',
  );
  static final Knob offersAfter = Knob(
    'offers_after_minutes',
    30,
    30,
    600,
    'Minutes of play before the first ad offer',
  );
  static final Knob visitorPace = Knob(
    'visitor_pace',
    1,
    1,
    6,
    'Times the wait between dream visitors',
  );
  static final Knob festivalShift = Knob(
    'festival_shift_days',
    0,
    -13,
    13,
    'Moves every festival by whole days (change it between two only)',
  );
  static final Knob openingUntil = Knob(
    'opening_until_day',
    0,
    0,
    40000,
    'Opening Night starts for new players until this day (days since 1970; '
        '0 = always)',
  );
  static final Knob review = Knob(
    'review_on',
    1,
    0,
    1,
    'Whether the store’s review window may be asked for',
  );
  static final Knob surveys = Knob(
    'surveys_on',
    1,
    0,
    1,
    'Whether the day 3 and day 10 questions show',
  );

  static final List<Knob> all = [
    income,
    moonstones,
    sea,
    garden,
    dunes,
    offersADay,
    offersAfter,
    visitorPace,
    festivalShift,
    openingUntil,
    review,
    surveys,
  ];

  /// Takes the values that make sense; the rest stay as built.
  static void apply(Map<String, double> values) {
    for (final k in all) {
      final v = values[k.key];
      k.value = v != null && v.isFinite && v >= k.min && v <= k.max
          ? v
          : k.base;
    }
  }

  static void reset() => apply(const {});
}
