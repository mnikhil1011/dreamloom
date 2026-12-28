import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/week.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/week_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../home/nothing_hidden_test.dart' show bodyOf;
import '../home/round19_test.dart' show veteran;
import '../world/world_test_utils.dart';

const _sent = {
  'id': 'snowball',
  'name': 'Snowball Fair',
  'currency': 'flakes',
  'blurb': 'Snow fell in the middle of a dream. Come and play.',
  'thanks': 'It melted. Thank you!',
  'icon': 'loom_isles_cloud',
  'color': '#BFE2FF',
  'prize': 'street_frog',
  'verb': 'Throw',
  'looms': [
    {
      'name': 'Snowballs',
      'helper': 'Pat',
      'icon': 'loom_sweet',
      'color': '#FFFFFF',
    },
    {
      'name': 'Snow forts',
      'helper': 'Bo',
      'icon': 'loom_isles_giant',
      'color': '#D9B8FF',
    },
    {
      'name': 'Sledges',
      'helper': 'Zip',
      'icon': 'loom_flying',
      'color': '#9FD8FF',
    },
    {
      'name': 'Snow moons',
      'helper': 'Luma',
      'icon': 'loom_space',
      'color': '#FFF1A8',
    },
  ],
};

void main() {
  setUpAll(loadFonts);
  tearDown(GameEvents.reset);

  void send(Object? theme, {List<String> order = const ['snowball']}) =>
      GameEvents.apply(
        jsonEncode({
          'themes': [theme],
          'weekends': {'order': order},
        }),
      );

  group('themes', () {
    test('ten at least, each with a prize of its own and its pictures', () {
      final all = GameEvents.themes.values;
      expect(all.length, greaterThanOrEqualTo(10));
      expect({for (final e in all) e.prize}, hasLength(all.length));
      expect({for (final e in all) e.currency}, hasLength(all.length));
      for (final e in all) {
        expect(Week.prizes, contains(e.prize), reason: e.id);
        expect(e.looms, hasLength(4));
        expect(e.goals, hasLength(10));
        for (final i in [e.icon, for (final l in e.looms) l.icon]) {
          expect(GameEvents.icons, contains(i));
        }
      }
      for (final i in GameEvents.icons) {
        expect(File('assets/svg/$i.svg').existsSync(), isTrue, reason: i);
      }
    });

    test('a whole theme comes by Remote Config', () {
      send(_sent);
      final e = GameEvents.edition(3);
      expect(e.name, 'Snowball Fair');
      expect(e.verb, 'Throw');
      expect(e.looms.first.output, GameEvents.starShower.looms.first.output);
      expect(GameEvents.byId(e.id), same(e));
      expect(e.id, startsWith('snowball_'));
    });

    test('one with a mistake in it is left out, never half shown', () {
      for (final (key, bad) in [
        ('id', 'star'),
        ('id', 'opening'),
        ('id', 'Snow 1'),
        ('name', ''),
        ('name', 'A name that is far too long for any button'),
        ('icon', 'no_such_picture'),
        ('color', 'red'),
        ('prize', 'castle'),
        ('looms', <Object>[]),
        ('looms', [1, 2, 3, 4]),
      ]) {
        send({..._sent, key: bad});
        expect(GameEvents.themes, hasLength(10), reason: '$key: $bad');
        expect(GameEvents.edition(1).id, startsWith('star_'));
      }
      send('nonsense');
      expect(GameEvents.themes['star'], GameEvents.starShower);
    });

    test('badges of a sent theme outlast it', () {
      const w = WeekState(
        badges: {'snowball': 2},
        tiers: {'snowball': 1},
        prizes: {'street_frog'},
      );
      final back = WeekState.fromJson(
        (jsonDecode(jsonEncode(w.toJson())) as Map).cast(),
      );
      expect(back.badges, w.badges);
      expect(back.tiers, w.tiers);
      expect(back.prizes, w.prizes);
      expect(
        WeekState.fromJson({
          'prizes': ['castle', 3],
        }).prizes,
        isEmpty,
      );
    });

    test('its progress waits when the game starts before the news', () {
      send(_sent);
      final e = GameEvents.edition(3);
      DateTime at(int h) =>
          DateTime.fromMillisecondsSinceEpoch(e.startMs + h * 3600000);
      var s = EventRules.tick(veteran(), 0, at(1));
      expect(s.event!.id, e.id);
      s = s.copyWith(event: s.event!.copyWith(earned: 700, currency: 700));
      GameEvents.reset();
      s = EventRules.tick(s, 1, at(2));
      expect(s.event!.id, isNot(e.id));
      send(_sent);
      s = EventRules.tick(s, 1, at(3));
      expect((s.event!.id, s.event!.earned), (e.id, 700));
    });
  });

  test('gold brings the prize, once and for good', () {
    final e = GameEvents.edition(1);
    var s = veteran();
    for (var n = 1; n <= 10; n++) {
      s = WeekRules.goal(s, e, n);
      expect(
        s.week.prizes,
        n < Week.goldAt ? isEmpty : {e.prize},
        reason: '$n',
      );
    }
    expect(Week.goldAt, Week.badgeAt[EventBadge.gold.index]);
  });

  test('every picture of the lawn and the months is in the game', () {
    final m = loadManifest();
    for (final MapEntry(:key, :value) in Week.prizes.entries) {
      expect(m[key], isNotNull, reason: key);
      expect(TownMap.lawnScale, contains(key));
      expect(
        File(IslandPic.asset('${value.folder}/$key')).existsSync(),
        isTrue,
        reason: key,
      );
    }
    expect(MonthLook.all, hasLength(12));
    expect({for (final l in MonthLook.all) l.name}, hasLength(12));
    for (final l in MonthLook.all) {
      for (final p in [l.piece, ...l.trees]) {
        expect(m[p], isNotNull, reason: p);
      }
    }
  });

  test('the lawn is open ground: nothing hides a prize', () {
    final m = loadManifest();
    Rect small(Rect r, double k) => Rect.fromLTRB(
      r.center.dx - r.width / 2 * k,
      r.bottom - r.height * k,
      r.center.dx + r.width / 2 * k,
      r.bottom,
    );
    final lawn = {
      for (final MapEntry(:key, value: (at, k)) in TownMap.lawn.entries)
        key: small(bodyOf(m, key, at), k),
    };
    for (var month = 1; month <= 12; month++) {
      final town = TownScene()..sync(veteran(), DateTime(2027, month, 9, 12));
      for (final s in town.scene.sprites) {
        if (m[s.nameAt(0)] == null) continue;
        final r = small(bodyOf(m, s.nameAt(0), s.pos), s.scale);
        for (final p in lawn.entries) {
          final o = r.intersect(p.value);
          expect(
            o.width > 25 && o.height > 25,
            isFalse,
            reason: '${s.id} ${s.nameAt(0)} and ${p.key}, month $month',
          );
        }
      }
      // Landmarks stand there too, late in the game.
      for (final MapEntry(:key, value: at) in TownMap.landmarks.entries) {
        final name = 'landmark_${key}_3';
        if (m[name] == null) continue;
        for (final p in lawn.entries) {
          final o = bodyOf(m, name, at).intersect(p.value);
          expect(o.width > 25 && o.height > 25, isFalse, reason: '$key $p');
        }
      }
    }
    for (final a in lawn.entries) {
      for (final b in lawn.entries) {
        if (a.key == b.key) continue;
        final o = a.value.intersect(b.value);
        expect(o.width > 8 && o.height > 8, isFalse, reason: '$a $b');
      }
    }
  });

  testWidgets('a prize stands in the town; a tap opens the week', (
    tester,
  ) async {
    final bank = testBank(decodeScale: 1);
    final g = veteran();
    final h = AppHarness(
      save: g.copyWith(week: WeekState(prizes: Week.prizes.keys.toSet())),
      sprites: () => bank,
    );
    await tester.runAsync(() => bank.ensure(loadManifest().sprites.keys));
    await h.pump(tester, width: 411, height: 860);
    await h.play(tester, const Duration(milliseconds: 300));
    final home = h.world.widget.home;
    final (at, _) = TownMap.lawn['street_wheel']!;
    home.flyTo(at);
    await h.settle(tester, frames: 40);
    if (captureScreens) {
      await capture(
        tester,
        const Key('screen'),
        'lawn',
        dir: 'docs/screens20',
        pixelRatio: 1.5,
      );
    }
    final (frog, _) = TownMap.lawn['isles_kite']!;
    final box = tester.renderObject<RenderBox>(
      find.byKey(const Key('world-home')),
    );
    await tester.tapAt(
      box.localToGlobal(home.camera.toScreen(frog)) - const Offset(0, 16),
    );
    await h.settle(tester, frames: 16);
    expect(find.byKey(const Key('week-sheet')), findsOneWidget);
  });
}
