/// Special nights (1.9, round 7): the real full and new moon, and the
/// festivals of the year. Each is a look, a small present and lights to
/// catch over the town, never a new currency or a new menu. A festival is
/// one line of data, so the calendar can also come from Remote Config
/// ([Nights.apply], `event_calendar` in store/remote_config.md).
library;

import 'dart:convert';

import 'moon.dart';

enum NightKind { fullMoon, newMoon, festival }

/// What a night looks like: its colours, what drifts through the air and
/// what hangs over the town. All of them are in the app, so a new festival
/// can be switched on with any of them.
enum NightLook {
  silver,
  shadow,
  colours,
  lamps,
  crescent,
  lanterns,
  blossom,
  hearts,
  clouds,
  snow,
  fireworks,
  stars,
}

class NightDef {
  const NightDef({
    required this.id,
    required this.name,
    required this.line,
    required this.look,
    this.kind = NightKind.festival,
    this.light = 'light',
    this.lights = 'lights',
  });

  /// Kept in saves (keepsakes) and in Remote Config.
  final String id;
  final String name;

  /// One sentence under the name: what is different tonight.
  final String line;
  final NightLook look;
  final NightKind kind;

  /// What is caught, one and many.
  final String light;
  final String lights;
}

/// A day of the calendar, without a time or a zone: a festival begins at
/// the player's own midnight.
class CalendarDay {
  const CalendarDay(this.year, this.month, this.day);

  /// 0 = every year.
  final int year;
  final int month;
  final int day;

  DateTime local(int inYear, [int plus = 0]) =>
      DateTime(year == 0 ? inYear : year, month, day + plus);

  static CalendarDay? parse(Object? raw) {
    if (raw is! String) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
    if (m == null) return null;
    final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
    final real = DateTime.utc(y, mo, d);
    if (y < 2026 || y > 2100 || real.month != mo || real.day != d) return null;
    return CalendarDay(y, mo, d);
  }
}

/// When a festival is: [days] days from [from].
class FestivalDate {
  const FestivalDate(this.night, this.from, this.days);

  final NightDef night;
  final CalendarDay from;
  final int days;
}

/// One special night (or festival) with its own hours.
class NightRun {
  const NightRun(this.def, this.start, this.end);

  final NightDef def;

  /// Local time, start inclusive, end exclusive.
  final DateTime start;
  final DateTime end;

  bool activeAt(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  /// The same name for the whole run, e.g. for the keepsake.
  String get id =>
      '${def.id}_${start.year}-${'${start.month}'.padLeft(2, '0')}'
      '-${'${start.day}'.padLeft(2, '0')}';
}

/// What one step of a night gives. The reward ids are those of
/// OfferRules.give, and "boost" is hours of 2x.
class NightTreat {
  const NightTreat(this.at, this.gift);

  /// Lights caught that day.
  final int at;
  final Map<String, double> gift;
}

abstract final class Nights {
  static const NightDef fullMoon = NightDef(
    id: 'full_moon',
    name: 'Full Moon Night',
    line: 'Rare dreams come three times as often tonight.',
    look: NightLook.silver,
    kind: NightKind.fullMoon,
    light: 'moonbeam',
    lights: 'moonbeams',
  );

  static const NightDef newMoon = NightDef(
    id: 'new_moon',
    name: 'Nightmare Night',
    line: 'No moon tonight. Little nightmares visit twice as often.',
    look: NightLook.shadow,
    kind: NightKind.newMoon,
    light: 'glow-worm',
    lights: 'glow-worms',
  );

  static const NightDef newYear = NightDef(
    id: 'new_year',
    name: 'New Year’s Night',
    line: 'The town dreams of everything still to come.',
    look: NightLook.fireworks,
    light: 'spark',
    lights: 'sparks',
  );
  static const NightDef lunarNewYear = NightDef(
    id: 'lunar_new_year',
    name: 'Lunar New Year',
    line: 'Red and gold lanterns for luck in every house.',
    look: NightLook.lanterns,
    light: 'lucky lantern',
    lights: 'lucky lanterns',
  );
  static const NightDef hearts = NightDef(
    id: 'hearts',
    name: 'Night of Hearts',
    line: 'Tonight the town dreams of somebody dear.',
    look: NightLook.hearts,
    light: 'heart',
    lights: 'hearts',
  );
  static const NightDef eid = NightDef(
    id: 'eid',
    name: 'Eid Lights',
    line: 'The new crescent is up, and sweets are on every table.',
    look: NightLook.crescent,
    light: 'star lantern',
    lights: 'star lanterns',
  );
  static const NightDef sleepDay = NightDef(
    id: 'sleep_day',
    name: 'The Great Sleep-In',
    line: 'World Sleep Day: the one party you can sleep through.',
    look: NightLook.clouds,
    light: 'pillow cloud',
    lights: 'pillow clouds',
  );
  static const NightDef holi = NightDef(
    id: 'holi',
    name: 'Holi: Dream Colours',
    line: 'Every dream is dipped in colour today.',
    look: NightLook.colours,
    light: 'puff of colour',
    lights: 'puffs of colour',
  );
  static const NightDef spring = NightDef(
    id: 'spring',
    name: 'Ugadi and Gudi Padwa',
    line: 'A new year in bloom, with mango leaves over the doors.',
    look: NightLook.blossom,
    light: 'blossom',
    lights: 'blossoms',
  );
  static const NightDef stars = NightDef(
    id: 'star_rain',
    name: 'Night of Falling Stars',
    line: 'The real August stars are falling. Look up tonight!',
    look: NightLook.stars,
    light: 'falling star',
    lights: 'falling stars',
  );
  static const NightDef onam = NightDef(
    id: 'onam',
    name: 'Onam Flowers',
    line: 'Flower carpets are laid at every door.',
    look: NightLook.blossom,
    light: 'flower',
    lights: 'flowers',
  );
  static const NightDef diwali = NightDef(
    id: 'diwali',
    name: 'Diwali Lamps',
    line: 'A little lamp for every window, and sweets for all.',
    look: NightLook.lamps,
    light: 'lamp',
    lights: 'lamps',
  );
  static const NightDef winter = NightDef(
    id: 'winter',
    name: 'Winter Lights',
    line: 'Snow is falling softly and the stoves are warm.',
    look: NightLook.snow,
    light: 'snowflake',
    lights: 'snowflakes',
  );

  static const List<NightDef> all = [
    fullMoon,
    newMoon,
    newYear,
    lunarNewYear,
    hearts,
    eid,
    sleepDay,
    holi,
    spring,
    stars,
    onam,
    diwali,
    winter,
  ];

  /// The year as built. Days that follow a moon are given by date, with a
  /// day to spare where calendars differ.
  static const List<FestivalDate> built = [
    FestivalDate(newYear, CalendarDay(0, 12, 31), 2),
    FestivalDate(hearts, CalendarDay(0, 2, 12), 3),
    FestivalDate(stars, CalendarDay(0, 8, 11), 3),
    FestivalDate(winter, CalendarDay(0, 12, 24), 3),
    FestivalDate(lunarNewYear, CalendarDay(2027, 2, 6), 3),
    FestivalDate(eid, CalendarDay(2027, 3, 9), 3),
    FestivalDate(sleepDay, CalendarDay(2027, 3, 12), 3),
    FestivalDate(holi, CalendarDay(2027, 3, 22), 3),
    FestivalDate(spring, CalendarDay(2027, 4, 7), 2),
    FestivalDate(onam, CalendarDay(2027, 9, 11), 2),
    FestivalDate(diwali, CalendarDay(2027, 10, 28), 3),
    FestivalDate(lunarNewYear, CalendarDay(2028, 1, 26), 3),
    FestivalDate(eid, CalendarDay(2028, 2, 26), 3),
    FestivalDate(holi, CalendarDay(2028, 3, 10), 3),
    FestivalDate(sleepDay, CalendarDay(2028, 3, 17), 3),
    FestivalDate(spring, CalendarDay(2028, 3, 26), 2),
    FestivalDate(onam, CalendarDay(2028, 8, 31), 3),
    FestivalDate(diwali, CalendarDay(2028, 10, 16), 3),
  ];

  static List<FestivalDate> _dates = built;
  static Set<String> _off = const {};

  /// Longest festival the calendar takes.
  static const int maxDays = 7;

  /// Moon nights run from noon to noon, so that one is there for whoever
  /// plays in the evening, at night or over breakfast.
  static const int moonFromHour = 12;

  // -------------------------------------------------------------- treats

  /// Lights to catch and what they bring: the same for every night, so
  /// there is nothing to learn. The first is a present for coming.
  static const List<NightTreat> moonTreats = [
    NightTreat(0, {'minutes': 5}),
    NightTreat(3, {'shards': 2}),
    NightTreat(8, {'minutes': 10}),
    NightTreat(15, {'cards': 1}),
    NightTreat(25, {'shards': 5}),
    NightTreat(40, {'stars': 10, 'rare': 1}),
  ];
  static const List<NightTreat> festivalTreats = [
    NightTreat(0, {'boost': 0.5}),
    NightTreat(3, {'shards': 2}),
    NightTreat(8, {'minutes': 10}),
    NightTreat(15, {'cards': 1}),
    NightTreat(25, {'shards': 4}),
    NightTreat(40, {'stars': 5, 'minutes': 20}),
  ];

  static List<NightTreat> treats(NightDef d) =>
      d.kind == NightKind.festival ? festivalTreats : moonTreats;

  /// Seconds of play between two lights.
  static const double lightMin = 10;
  static const double lightMax = 20;

  /// "A shower of lights", for an ad: this many at once.
  static const int shower = 10;

  /// What the ad pays if the night ended while it played.
  static const Map<String, double> instead = {'minutes': 10};

  /// How much more often rare dreams come under a full moon, and how much
  /// sooner the next nightmare under none. Only while the game is open.
  static const double rareDreams = 3;
  static const double nightmares = 2;

  // ------------------------------------------------------------ calendar

  static NightRun? _moon(DateTime near, {required bool full}) {
    final def = full ? fullMoon : newMoon;
    if (_off.contains(def.id)) return null;
    final d = Moon.nightOf(near);
    return NightRun(
      def,
      DateTime(d.year, d.month, d.day, moonFromHour),
      DateTime(d.year, d.month, d.day + 1, moonFromHour),
    );
  }

  /// The full or new moon's night at [now], or null. It also holds while a
  /// festival has the stage.
  static NightRun? moonAt(DateTime now) {
    final t = now.toLocal();
    for (final full in [true, false]) {
      final run = _moon(Moon.nearest(t, full: full), full: full);
      if (run != null && run.activeAt(t)) return run;
    }
    return null;
  }

  static Iterable<NightRun> _festivals(int year) sync* {
    for (final f in _dates) {
      if (_off.contains(f.night.id)) continue;
      // Once for a dated one, whatever year is asked for.
      if (f.from.year != 0 && (f.from.year - year).abs() > 1) continue;
      yield NightRun(f.night, f.from.local(year), f.from.local(year, f.days));
    }
  }

  /// What the town celebrates at [now]: a festival first, then the moon.
  static NightRun? at(DateTime now) {
    final t = now.toLocal();
    // A yearly one may have begun last December.
    for (final y in [t.year, t.year - 1]) {
      for (final run in _festivals(y)) {
        if (run.activeAt(t)) return run;
      }
    }
    return moonAt(now);
  }

  /// Everything that begins after [now], soonest first, up to [days] ahead.
  static List<NightRun> coming(DateTime now, {int days = 60}) {
    final t = now.toLocal();
    final until = DateTime(t.year, t.month, t.day + days);
    final out = <String, NightRun>{};
    void add(NightRun? r) {
      if (r != null && r.start.isAfter(t) && r.start.isBefore(until)) {
        out[r.id] = r;
      }
    }

    for (final y in [t.year, t.year + 1]) {
      _festivals(y).forEach(add);
    }
    for (final full in [true, false]) {
      var from = t.subtract(const Duration(days: 2));
      while (from.isBefore(until)) {
        final m = Moon.next(from, full: full);
        add(_moon(m, full: full));
        from = m.add(const Duration(days: 20));
      }
    }
    return out.values.toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  // ------------------------------------------------------- Remote Config

  /// Takes a calendar from Remote Config: `{"festivals": [{"id": "holi",
  /// "from": "2029-03-01", "days": 3}, ...], "off": ["hearts"]}`. A known
  /// id needs only its dates (they replace the built ones of that year); a
  /// new one also a name, a line and a look. What makes no sense is left
  /// out; a text that can't be read changes nothing.
  static void apply(String json) {
    reset();
    if (json.trim().isEmpty) return;
    Object? raw;
    try {
      raw = jsonDecode(json);
    } on FormatException {
      return;
    }
    if (raw is! Map) return;
    final off = raw['off'];
    if (off is List) _off = Set.unmodifiable(off.whereType<String>());
    final list = raw['festivals'];
    if (list is! List) return;
    final sent = [for (final f in list.take(60)) ?_festival(f)];
    _dates = List.unmodifiable([
      ...sent,
      for (final b in built)
        if (!sent.any(
          (s) =>
              s.night.id == b.night.id &&
              (b.from.year == 0 || b.from.year == s.from.year),
        ))
          b,
    ]);
  }

  static void reset() {
    _dates = built;
    _off = const {};
  }

  static FestivalDate? _festival(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final from = CalendarDay.parse(raw['from']);
    final days = raw['days'] ?? 1;
    if (id is! String ||
        !RegExp(r'^[a-z][a-z0-9_]{1,30}$').hasMatch(id) ||
        from == null ||
        days is! int ||
        days < 1 ||
        days > maxDays) {
      return null;
    }
    NightDef? known;
    for (final d in all) {
      if (d.id == id) known = d;
    }
    if (known != null && known.kind != NightKind.festival) return null;
    String? text(String key, int most) {
      final v = raw[key];
      return v is String && v.trim().isNotEmpty && v.length <= most
          ? v.trim()
          : null;
    }

    final name = text('name', 28) ?? known?.name;
    final line = text('line', 90) ?? known?.line;
    final look = NightLook.values.asNameMap()[raw['look']] ?? known?.look;
    if (name == null || line == null || look == null) return null;
    return FestivalDate(
      NightDef(
        id: id,
        name: name,
        line: line,
        look: look,
        light: text('light', 20) ?? known?.light ?? 'light',
        lights: text('lights', 20) ?? known?.lights ?? 'lights',
      ),
      from,
      days,
    );
  }
}
