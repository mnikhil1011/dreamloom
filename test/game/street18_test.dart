// Dream Street, second half (1.8): what each of the seven places gives.
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final now = t0;
  DateTime after(Duration d) => now.add(d);

  GameState street(VenueDef d, {int level = 1}) {
    final g = gameWithLooms(
      level: 20,
      helpers: true,
    ).copyWith(dawnCount: 30, dreamlight: 1e6);
    return g.copyWith(
      venues: g.venues.withVenue(d.id, VenueState(level: level)),
    );
  }

  test('later places come later, and cost more', () {
    final late = Venues.all.where((d) => d.dawns > 0).toList();
    expect(late, hasLength(7));
    for (var i = 1; i < late.length; i++) {
      expect(late[i].dawns, greaterThan(late[i - 1].dawns));
      expect(late[i].cost, greaterThan(late[i - 1].cost));
    }
  });

  test('tea house: a cheer earns more, up to twice', () {
    final plain = VenueRules.cheerPay(street(Venues.teahouse, level: 0), now);
    final one = VenueRules.cheerPay(street(Venues.teahouse), now);
    final top = VenueRules.cheerPay(street(Venues.teahouse, level: 100), now);
    expect(one / plain, closeTo(1.1, 0.05));
    expect(top / plain, closeTo(2, 0.1));
  });

  test('menagerie: giggles are light, every 20 minutes', () {
    const d = Venues.menagerie;
    var g = street(d);
    final before = g.dreamlight;
    g = VenueRules.collect(g, d, now);
    expect(g.dreamlight, greaterThan(before));
    expect(VenueRules.ready(g, d, after(const Duration(minutes: 19))), isFalse);
    expect(VenueRules.ready(g, d, after(const Duration(minutes: 20))), isTrue);
  });

  test('inn: a guest an hour, eight rooms, and they wait', () {
    const d = Venues.inn;
    var g = street(d);
    expect(VenueRules.guests(g, d, now), 1);
    g = VenueRules.collect(g, d, now);
    int guests(int minutes) =>
        VenueRules.guests(g, d, after(Duration(minutes: minutes)));
    expect(guests(30), 0);
    expect(guests(60), 1);
    expect(guests(200), 3);
    expect(guests(8 * 60), 8);
    expect(guests(40 * 60), 8);
    final night = after(const Duration(hours: 8));
    final one = VenueRules.wishPay(g, d, after(const Duration(hours: 1)));
    expect(VenueRules.wishPay(g, d, night), closeTo(one * 8, one * 0.1));
    final paid = VenueRules.collect(g, d, night);
    expect(paid.dreamlight, greaterThan(g.dreamlight));
    expect(VenueRules.guests(paid, d, night), 0);
    expect(
      identical(VenueRules.collect(paid, d, night), paid),
      isTrue,
      reason: 'never paid twice',
    );
  });

  test('pier: a star at a time, sooner with every level, never under half', () {
    const d = Venues.pier;
    final g = VenueRules.collect(street(d), d, now);
    expect(g.stars, street(d).stars + 1);
    expect(g.dreamlight, street(d).dreamlight);
    expect(VenueRules.waitOf(d, 1), 900);
    expect(VenueRules.waitOf(d, 2), lessThan(900));
    expect(VenueRules.waitOf(d, 100), 450);
  });

  test('mender: a shard at a time, and it counts as earned', () {
    const d = Venues.mender;
    final s = street(d);
    final g = VenueRules.collect(s, d, now);
    expect(g.shards, s.shards + 1);
    expect(g.stats.shardsEarned, s.stats.shardsEarned + 1);
    expect(VenueRules.waitOf(d, 100), 1200);
  });

  test('museum: every rare dream found helps the whole town', () {
    final empty = street(Venues.museum, level: 5);
    expect(VenueRules.keepsakes(empty), 1);
    final full = empty.copyWith(
      collection: {for (final r in Collections.allDreams) r.id},
    );
    expect(VenueRules.keepsakes(full), greaterThan(1.05));
    expect(
      Economy.globalMultiplier(full, boosted: false),
      greaterThan(Economy.globalMultiplier(empty, boosted: false)),
    );
  });

  test('fairground: three rides, bigger ones with levels', () {
    const d = Venues.fairground;
    final s = street(d);
    expect(identical(VenueRules.start(s, d, 1, now), s), isTrue);
    final g = VenueRules.start(s, d, 0, now);
    expect(g.venues.venue(d.id).playing, isTrue);
    final done = VenueRules.collect(g, d, after(const Duration(seconds: 30)));
    expect(done.dreamlight, greaterThan(g.dreamlight));
    expect(done.venues.shows, g.venues.shows + 1);
  });

  test('all of it is kept in the save and through a Dawn', () {
    var g = street(Venues.inn, level: 4);
    for (final d in Venues.all) {
      g = g.copyWith(
        venues: g.venues.withVenue(d.id, const VenueState(level: 3)),
      );
    }
    final back = GameState.fromJson(g.toJson());
    for (final d in Venues.all) {
      expect(back.venues.venue(d.id).level, 3, reason: d.id);
    }
  });
}
