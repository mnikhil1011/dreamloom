import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

GameState _rich() => gameWithLooms(level: 40, helpers: true).copyWith(
  town: 2,
  shards: 77,
  skills: {'inc_warm', 'auto_shift'},
  cards: const {
    'flying': CardState(rarity: 2, level: 7, copies: 5),
    'isles_cloud': CardState(level: 1),
  },
  collection: {'cosy_cat'},
  rareMeter: 12.5,
  rareNextAt: 40000,
  missions: const MissionBoard(
    day: 20000,
    week: 2857,
    daily: [
      Mission(
        templateId: 'd_taps',
        target: 100,
        baseline: 4,
        progress: 9,
        seed: 3,
      ),
    ],
    weekly: [Mission(templateId: 'w_rare', target: 3, claimed: true)],
  ),
  commissions: const [
    Commission(
      seq: 4,
      town: 2,
      loom: 3,
      kind: CommissionKind.reachLevel,
      target: 55,
      durationMs: 600000,
      reward: Reward(stars: 3, shards: 2, cards: 2, cardRarity: Rarity.epic),
      acceptedMs: 1000,
      progress: 41,
    ),
  ],
  commissionNextMs: 99,
  commissionSeq: 4,
  lucid: const LucidState(nextMs: 5, visibleUntilMs: 6, endMs: 7),
  jarStars: 12,
  jarPoints: 3,
  event: const EventProgress(
    id: 'lantern_2027',
    currency: 5,
    earned: 50,
    looms: [
      EventLoom(level: 3, hasHelper: true, progress: 0.5, running: true),
      EventLoom(),
      EventLoom(),
      EventLoom(),
    ],
    goalsReached: 1,
    lastMs: 8,
  ),
  highTideCycle: 12,
  autoBuyTimer: 4.5,
);

void main() {
  group('content state JSON', () {
    test('a rich state survives a save round trip', () {
      final s = _rich();
      final again = decodeSave(encodeSave(s));
      expect(again.toJson(), s.toJson());
      expect(again.cards, s.cards);
      expect(again.missions, s.missions);
      expect(again.commissions, s.commissions);
      expect(again.lucid, s.lucid);
      expect(again.event, s.event);
      expect(again.stats, s.stats);
      expect(again.town, 2);
      expect(again.townDef.name, isNotEmpty);
    });

    test('value classes compare by value', () {
      final a = _rich();
      final b = decodeSave(encodeSave(a));
      expect(a.missions.hashCode, b.missions.hashCode);
      expect(a.commissions.first.hashCode, b.commissions.first.hashCode);
      expect(a.event.hashCode, b.event.hashCode);
      expect(a.lucid.hashCode, b.lucid.hashCode);
      expect(a.stats.hashCode, b.stats.hashCode);
      expect(a.cards['flying'].hashCode, b.cards['flying'].hashCode);
      expect(a.stats == a.stats.copyWith(taps: 1), isFalse);
    });

    test('bad content fields fall back to defaults', () {
      final json = _rich().toJson()
        ..['town'] = 9
        ..['shards'] = 'many'
        ..['skills'] = [1, 'inc_warm', null]
        ..['cards'] = {
          'ghost_loom': {'level': 3},
          'flying': 'x',
        }
        ..['missions'] = {'daily': 'nope'}
        ..['commissions'] = [
          {'seq': 1},
          5,
        ]
        ..['lucid'] = []
        ..['event'] = {'currency': 3}
        ..['rareMeter'] = double.nan.toString();
      final s = GameState.fromJson(json);
      expect(s.town, 0);
      expect(s.shards, 0);
      expect(s.skills, {'inc_warm'});
      expect(s.cards, isEmpty);
      expect(s.missions.daily, isEmpty);
      expect(s.lucid, const LucidState());
      expect(s.event, isNull);
      expect(s.rareMeter, 0);
      for (final c in s.commissions) {
        expect(c.target.isFinite, isTrue);
      }
    });

    test('the event can be cleared', () {
      final s = _rich();
      expect(s.copyWith(clearEvent: true).event, isNull);
      expect(s.copyWith().event, s.event);
    });

    test('Stats.raised only raises', () {
      expect(Stats.raised(const [1, 5, 2], 1, 3), [1, 5, 2]);
      expect(Stats.raised(const [1, 5, 2], 2, 9), [1, 5, 9]);
    });

    test('missing stat lists load as zeros', () {
      final s = GameState.fromJson({
        'schemaVersion': 2,
        'stats': {'taps': 3},
      });
      expect(s.stats.townNights, [0, 0, 0]);
      expect(s.stats.townBestOwned, [0, 0, 0]);
      expect(s.stats.taps, 3);
    });
  });

  group('migration v1 to v2', () {
    test('seeds the new counters from the v1 save', () async {
      final raw = jsonDecode(
        await File('test/fixtures/saves/save_v1.json').readAsString(),
      ) as Map<String, Object?>;
      final m = migrateV1ToV2(raw);
      expect(m['schemaVersion'], 2);
      final s = decodeSave(jsonEncode(raw));
      expect(s.schemaVersion, currentSchemaVersion);
      expect(s.town, 0);
      expect(s.stats.levelsBought, 40);
      expect(s.stats.helpersHired, 1);
      expect(s.stats.chestsClaimed, 2);
      expect(s.stats.townNights, [1, 0, 0]);
      expect(s.stats.townBestOwned, [2, 0, 0]);
      expect(s.stats.townBestLevel, [30, 0, 0]);
      // Old progress is all still there; new content starts empty.
      expect(s.moonstones, 11);
      expect(s.stats.taps, 321);
      expect(s.shards, 0);
      expect(s.skills, isEmpty);
      expect(s.cards, isEmpty);
      expect(s.event, isNull);
    });

    test('survives a v1 save with odd fields', () {
      final m = migrateV1ToV2({
        'schemaVersion': 1,
        'looms': [
          {'level': 'x'},
          5,
          {'level': 3.0, 'hasHelper': true},
        ],
        'stats': 'broken',
      });
      final s = GameState.fromJson(m);
      expect(s.stats.levelsBought, 3);
      expect(s.stats.helpersHired, 1);
      expect(s.stats.townNights, [0, 0, 0]);
    });

    test('the v2 fixture loads every content field', () async {
      final s = decodeSave(
        await File('test/fixtures/saves/save_v2.json').readAsString(),
      );
      expect(s.town, 1);
      expect(s.shards, 42);
      expect(s.skills, contains('dawn_song'));
      expect(
        s.cards['flying'],
        const CardState(rarity: 1, level: 4, copies: 3),
      );
      expect(s.cards['harbour_gull']!.level, 2);
      expect(s.collection.length, 3);
      expect(s.missions.daily.length, 3);
      expect(s.missions.daily.first.claimed, isTrue);
      expect(s.commissions.single.kind, CommissionKind.produce);
      expect(s.commissions.single.reward.shards, 4);
      expect(s.jarStars, 23);
      expect(s.stats.townNights, [6, 3, 0]);
      expect(s.stats.bestRunEarned, 4e13);
      expect(s.highTideCycle, 3000000);
    });
  });
}
