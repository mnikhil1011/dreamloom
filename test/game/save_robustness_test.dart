import 'package:dreamloom/config/roster.dart';

import 'dart:convert';
import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:dreamloom/game/model/bedtime_state.dart';
import 'package:dreamloom/game/model/homecoming_state.dart';
import 'package:dreamloom/game/model/nights_state.dart';
import 'package:dreamloom/game/model/week_state.dart';
import 'package:dreamloom/game/model/social_state.dart';
import 'package:dreamloom/game/model/offers_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// A save with something in every field, so fuzzing has values to break.
GameState _rich() => gameWithLooms(level: 40, helpers: true).copyWith(
  town: 1,
  shards: 77,
  stars: 40,
  skills: {'inc_warm', 'auto_shift'},
  cards: const {
    'flying': CardState(rarity: 2, level: 7, copies: 5),
    'isles_cloud': CardState(level: 1),
  },
  collection: {'cosy_cat'},
  claimedAchievements: {'own_flying'},
  grantedTokens: {'tok'},
  rareMeter: 12.5,
  rareNextAt: 40000,
  chestLastDay: 20000,
  chestStreak: 3,
  chestGraceWeek: 2856,
  nudgeTimes: const [1700000000000],
  missions: const MissionBoard(
    day: 20000,
    week: 2857,
    daily: [Mission(templateId: 'd_taps', target: 100, baseline: 4)],
    weekly: [Mission(templateId: 'w_rare', target: 3, claimed: true)],
    dailyBonus: true,
    chestSteps: 1,
  ),
  commissions: const [
    Commission(
      seq: 4,
      town: 1,
      loom: 3,
      kind: CommissionKind.reachLevel,
      target: 55,
      durationMs: 600000,
      reward: Reward(stars: 3, shards: 2, cards: 2),
      acceptedMs: 1000,
      progress: 41,
    ),
  ],
  lucid: const LucidState(nextMs: 5, visibleUntilMs: 6, endMs: 7),
  jarStars: 12,
  event: const EventProgress(
    id: 'lantern_2027',
    currency: 5,
    earned: 50,
    looms: [EventLoom(level: 3), EventLoom(), EventLoom(), EventLoom()],
    goalsReached: 1,
  ),
  invite: const InviteState(myCode: 'DREAM-ABCD', friendsRewarded: 2),
  porch: 25,
  unlocked: const {'well', 'loom', 'post', 'works', 'market', 'edge'},
  seenLessons: const {'well', 'loom'},
  research: const ResearchState(
    done: {'res_buckets'},
    activeId: 'res_satchels',
    startMs: 1,
    endMs: 2,
  ),
  moments: const MomentBoard(
    active: [
      MapMoment(seq: 2, kind: MomentKind.jammedLoom, untilMs: 9, target: 101),
      MapMoment(seq: 3, kind: MomentKind.merchant, untilMs: 9, price: 5),
    ],
    nextMs: 4,
    seq: 3,
  ),
  minigames: const {
    'nightmare_run': MinigameState(level: 2, plays: 1, rechargeMs: 5),
    'bottle': MinigameState(level: 1, startedMs: 3, best: 4),
  },
  venues: const VenuesState(
    goal: 7,
    mark: 3,
    cheers: 9,
    boosts: {
      'loom_0': TapBoost(taps: [7, 8], moteMs: 9),
    },
    mote: 'well',
    nextMote: 11,
    shows: 2,
    hurryMs: 1700000000006,
    drops: 12,
    dropMs: [1, 2, 3, 4, 5],
    golden: 2,
    venues: {
      'theater': VenueState(level: 3, show: 1, startMs: 5, endMs: 9, times: 4),
    },
  ),
  launch: const LaunchState(
    pass: PassState(
      season: 2,
      startMs: 1700000000001,
      points: 130,
      taken: {1, 2, 5},
      bought: true,
      ahead: 2,
      aheadMidnight: 1,
      midnight: true,
      midnightTaken: {1},
      seen: 44,
      day: 20001,
      today: 7,
    ),
    packUntil: {IslandId.sleepsea: 1700000000002},
    packs: {IslandId.dunes},
    openingMs: 1700000000003,
    keepsake: true,
    reviewMs: 1700000000004,
    reviewDue: true,
    surveys: {3},
  ),
  nights: const NightsState(
    day: 'holi_2027-03-22:20899',
    caught: 9,
    taken: 3,
    nextAt: 812.5,
    shower: 4,
    dayIndex: 20899,
    keepsakes: {'full_moon_2027-02-20'},
  ),
  week: const WeekState(
    monday: 20898,
    tasks: [RushTask(id: 'rush_levels', baseline: 12, target: 20, done: true)],
    tickets: 4,
    spins: 23,
    sinceBig: 6,
    freeDay: 20900,
    badges: {'star': 6},
    tiers: {'star': 2},
    deeds: 311,
    last: EventProgress(id: 'old_event', earned: 12, lastMs: 77),
  ),
  homecoming: const HomecomingState(
    startDay: 20890,
    waiting: true,
    glow: 512.5,
    taken: 2,
    step: 2,
    baseline: 41,
    target: 1,
    day: 20898,
  ),
  bedtime: const BedtimeState(
    dream: BuildGroup.fun,
    picked: 20899,
    today: BuildGroup.weave,
    day: 20899,
    cards: [
      Postcard(
        day: 20899,
        dream: BuildGroup.weave,
        town: 12,
        places: ['loom_0', 'works'],
        framed: true,
      ),
    ],
  ),
  social: const SocialState(
    taken: {'friend-1'},
    rung: 3,
    lanterns: 1,
    linkSent: true,
    avatar: 'cap_plum',
    bestFriend: true,
    clanLevel: 3,
    rules: true,
    young: true,
    left: true,
    hideGlobal: true,
    hideClan: true,
  ),
  offers: const OffersState(
    day: 20000,
    used: {'dailyChest': 1, 'islandSpeed:dunes': 2},
    total: 3,
    nextVisit: 5400,
    visits: 2,
    open: [
      Offer(
        kind: AdPlacement.islandHarvest,
        island: IslandId.sleepsea,
        untilMs: 1700000000000,
        gift: {'pearl0': 3, 'pearl2': 1},
      ),
    ],
  ),
  islands: const IslandsState(
    boatRepaired: true,
    bottleRead: true,
    visited: {IslandId.sleepsea},
    place: IslandId.sleepsea,
    garden: _garden,
    dunes: _dunes,
  ),
  companions: const CompanionsState(
    levels: {'puddlemoth': 2, 'boo_hum': 1},
    active: ['puddlemoth'],
    nook: [7],
    hatched: 3,
    essence: 12,
  ),
  stations: {
    for (final id in StationId.values)
      id: const StationState(
        level: 3,
        keeper: true,
        keeperLevel: 2,
        stock: 4,
        carriers: 2,
        speed: 1,
        skillEndMs: 1,
        skillReadyMs: 2,
        boostEndMs: 3,
        tracks: [2, 1, 1],
        runEndMs: 4,
        choice: 1,
        meter: 0.5,
      ),
  },
);

/// A garden with every field set.
const GardenState _garden = GardenState(
  startedMs: 5,
  dust: 90,
  lifetimeDust: 400,
  fruit: 12,
  seeds: {0: 2, 3: 1},
  stars: {0: 4, 12: 5},
  known: {0, 1, 12},
  plots: [
    GardenPlot(kind: 0, startMs: 3, misted: true, stored: 2),
    GardenPlot(kind: 12, startMs: 4),
    GardenPlot.empty,
    GardenPlot.empty,
    GardenPlot.empty,
    GardenPlot.empty,
  ],
  crosses: [GardenCross(a: 0, b: 12, startMs: 6, seconds: 20), null, null],
  levels: {
    GardenUpgrade.plots: 1,
    GardenUpgrade.gardener: 1,
    GardenUpgrade.soil: 3,
  },
  placed: {0: 7, 1: 1},
  run: GardenRun(7, 60),
  runsDone: 2,
  harvests: 30,
  crossed: 3,
  mists: 9,
  moths: 4,
  visitMs: 8,
  starLooms: 2,
  sand: 3,
  goal: 5,
);

/// The Dunes with every field set.
const DunesState _dunes = DunesState(
  startedMs: 5,
  sand: 900,
  lifetimeSand: 4000,
  sleep: 12,
  lifetimeSleep: 30,
  opened: {0, 1, 2, 3},
  emptied: {0: 6, 1: 6},
  caravans: [
    Caravan(
      a: 0,
      b: 1,
      startMs: 6,
      tripMs: 90000,
      load: DuneLoad(sand: 5, sleep: 1, loads: 1, mixed: 1),
      yard: DuneLoad(sand: 9, loads: 2, goods: {Good.tea: 2}),
    ),
    Caravan(a: 2, b: 3),
  ],
  levels: {DuneUpgrade.caravans: 1, DuneUpgrade.masters: 1},
  sleepers: 4,
  bank: 12.5,
  flips: 2,
  contracts: [
    DuneContract(seq: 1, good: Good.tea, need: 3, startMs: 7, have: 1),
    null,
    null,
  ],
  contractSeq: 4,
  contractsDone: 1,
  week: 1,
  weekHave: 3,
  weekPaid: true,
  letters: 1,
  loads: 11,
  handTrips: 5,
  mixed: 4,
  finds: 2,
  stormSeen: 3,
  cratesUsed: 1,
  crateMs: 8,
  awake: true,
  wishes: 1,
  goal: 6,
);

/// Every number anywhere in [v] (a JSON-like tree).
Iterable<num> _numbers(Object? v) sync* {
  if (v is num) yield v;
  if (v is List) {
    for (final e in v) {
      yield* _numbers(e);
    }
  }
  if (v is Map) {
    for (final e in v.values) {
      yield* _numbers(e);
    }
  }
}

/// Exercises the engine on a loaded save; none of it may throw.
void _play(GameState s, DateTime now) {
  final rng = DartRandomSource(1);
  var g = Engine.tick(s, 1, now, rng);
  g = Engine.applyOffline(g, Engine.computeOffline(g, now), now);
  for (var i = 0; i < g.looms.length; i++) {
    g = Engine.tapLoom(g, i, now);
    g = Engine.buyLevels(g, i, BuyMode.max, now);
    g = Engine.hireHelper(g, i, now);
  }
  Engine.chestStatus(g, now);
  g = Engine.claimChest(g, now);
  for (final b in Roster.all) {
    g = GrowthRules.build(g, b, now);
  }
  for (final j in g.growth.jobs) {
    g = GrowthRules.skip(GrowthRules.cut(g, j.id, now), j.id, now);
  }
  for (var i = 0; i < 4; i++) {
    g = Engine.eventTapLoom(g, i, now);
    g = Engine.eventBuyLevels(g, i, 1, now);
    g = Engine.eventHireHelper(g, i, now);
  }
  for (var i = 0; i < g.commissions.length; i++) {
    Engine.claimCommission(g, i, now);
  }
  for (var i = 0; i < g.missions.daily.length; i++) {
    Engine.claimMission(g, weekly: false, index: i);
  }
  for (final id in g.cards.keys) {
    Engine.levelUpCard(g, id);
  }
  Engine.claimableAchievements(g);
  Engine.murmur(g, now);
  Engine.stationRates(g, now);
  Engine.nextUnlock(g);
  Engine.districts(g);
  Engine.lessonDue(g, now);
  Engine.workers(g);
  g = Engine.tapWell(g, now);
  g = Engine.tapPost(g, now);
  g = Engine.runLine(g, now);
  for (final id in StationId.values) {
    g = Engine.buyStationLevel(g, id, now);
    g = Engine.hireKeeper(g, id, now);
    g = Engine.trainKeeper(g, id, now);
    g = Engine.useKeeperSkill(g, id, now);
    g = Engine.lightLantern(g, id, now);
  }
  g = Engine.buyCarrier(g, now);
  g = Engine.buySpeed(g, now);
  for (final m in Machine.values) {
    g = Engine.buyMachine(g, m, now);
  }
  g = Engine.setFeatured(g, 1);
  g = Engine.startResearch(g, 'res_buckets', now);
  g = Engine.rushResearch(g, now);
  for (final m in Engine.moments(g, now)) {
    g = Engine.tapMoment(g, m.seq, now);
  }
  for (final id in ['nightmare_run', 'bottle']) {
    g = Engine.buildMinigame(g, id, now);
    g = Engine.startMinigame(g, id, now);
    g = Engine.finishMinigame(g, id, 500, now).state;
  }
  g = Engine.hatch(g, now).state;
  for (final id in g.companions.levels.keys) {
    g = Engine.feedCompanion(g, id);
    g = Engine.setActiveCompanion(g, id);
  }
  g = GardenRules.collectAll(GardenRules.advance(g, now), now);
  for (final u in GardenUpgrade.values) {
    g = GardenRules.buy(g, u);
  }
  g = GardenRules.plantEmpties(g, 0, now);
  g = GardenRules.placeAll(GardenRules.mistAll(g, now), 0);
  g = GardenRules.cross(g, 0, 12, now);
  g = GardenRules.sendRun(GardenRules.greet(g, now), 60, now);
  g = DunesRules.sellAll(DunesRules.dig(g, now), now);
  for (final u in DuneUpgrade.values) {
    g = DunesRules.buy(g, u);
  }
  for (final l in Lull.values) {
    g = DunesRules.spread(g, l, now);
  }
  g = DunesRules.send(g, 0, 1, now);
  g = DunesRules.claimWeek(DunesRules.claimContract(g, 0, now), now);
  g = DunesRules.wish(DunesRules.wake(g));
  g = DunesRules.flip(g, null, now).state;
  g = GrowthRules.addLevels(g, 1);
  Engine.tick(g, 1, now, rng);
  encodeSave(g);
}

void main() {
  group('loading bad numbers', () {
    test('an infinite dreamlight loads finite and can be saved again', () {
      final s = decodeSave('{"schemaVersion":2,"dreamlight":1e400}');
      expect(s.dreamlight.isFinite, isTrue);
      expect(() => encodeSave(s), returnsNormally);
    });

    test('infinite or huge whole numbers load without throwing', () {
      for (final key in [
        'stars',
        'moonstones',
        'lastSeenMs',
        'starterPackDeadlineMs',
        'chestStreak',
      ]) {
        expect(
          () => decodeSave('{"schemaVersion":2,"$key":1e400}'),
          returnsNormally,
          reason: key,
        );
      }
      expect(
        () => decodeSave('{"schemaVersion":1e400,"stars":1}'),
        throwsA(isA<FormatException>()),
      );
    });

    test('NaN and infinity in nested objects fall back', () {
      final json = _rich().toJson()
        ..['totalEarned'] = double.infinity
        ..['runEarned'] = double.nan
        ..['looms'] = [
          {'level': double.infinity, 'progress': double.nan},
        ]
        ..['missions'] = {
          'daily': [
            {'templateId': 'd_taps', 'target': double.infinity},
          ],
        }
        ..['event'] = {'id': 'lantern_2027', 'earned': double.negativeInfinity};
      final s = GameState.fromJson(json);
      final numbers = _numbers(s.toJson()).toList();
      expect(numbers.every((n) => n.isFinite), isTrue);
      expect(() => encodeSave(s), returnsNormally);
    });

    test('an old save with infinite numbers still migrates', () {
      for (final v in [0, 1]) {
        final s = decodeSave(
          '{"schemaVersion":$v,"dawnCount":1e400,'
          '"looms":[{"level":1e400},{"level":-1e400,"hasHelper":true}],'
          '"stats":{"bestChestStreak":1e400}}',
        );
        expect(s.stats.townNights.every((n) => n >= 0), isTrue);
        expect(s.stats.levelsBought, greaterThanOrEqualTo(0));
      }
    });

    test('a non-string invite code is ignored', () {
      final s = GameState.fromJson({
        'invite': {'myCode': 5, 'appliedCode': true},
      });
      expect(s.invite.myCode, isNull);
      expect(s.invite.appliedCode, isNull);
    });
  });

  group('loading out-of-range values', () {
    test('a save without its first loom gets it back', () {
      final json = _rich().toJson()..['looms'] = <Object?>[];
      final s = decodeSave(jsonEncode(json));
      expect(s.looms.first.level, 1);
    });

    test('negative counts and levels load as zero', () {
      final json = _rich().toJson()
        ..['stars'] = -5
        ..['shards'] = -9
        ..['moonstones'] = -3
        ..['dreamlight'] = -100.0
        ..['jarStars'] = -2
        ..['looms'] = [
          {'level': -4, 'upgrades': -1, 'progress': -50.0, 'hasHelper': true},
        ];
      final s = GameState.fromJson(json);
      expect(s.stars, 0);
      expect(s.shards, 0);
      expect(s.moonstones, 0);
      expect(s.dreamlight, 0);
      expect(s.jarStars, 0);
      expect(s.looms[0].level, 0);
      expect(s.looms[0].progress, 0);
    });

    test('a chest streak outside 0-7 cannot crash the chest', () {
      for (final streak in [-3, 0, 7, 40]) {
        final s = GameState.fromJson({
          'chestLastDay': localDayIndex(t0) - 1,
          'chestStreak': streak,
        });
        final status = Engine.chestStatus(s, t0);
        expect(() => status.stars, returnsNormally, reason: '$streak');
        expect(() => Engine.claimChest(s, t0), returnsNormally);
      }
    });

    test('unknown skill, rare dream and achievement ids are dropped', () {
      final s = GameState.fromJson({
        'skills': ['inc_warm', 'no_such_node'],
        'collection': ['cosy_cat', 'ghost_dream'],
        'claimedAchievements': ['own_flying', 'never_was'],
      });
      expect(s.skills, {'inc_warm'});
      expect(s.collection, {'cosy_cat'});
      expect(s.claimedAchievements, {'own_flying'});
    });

    test('duplicate ids collapse to one', () {
      final s = GameState.fromJson({
        'skills': ['inc_warm', 'inc_warm'],
        'collection': ['cosy_cat', 'cosy_cat'],
      });
      expect(s.skills.length, 1);
      expect(s.collection.length, 1);
    });

    test('a card level beyond any max is clamped', () {
      final s = GameState.fromJson({
        'cards': {
          'flying': {'rarity': 3, 'level': 1000000, 'copies': -5},
        },
      });
      final c = s.cards['flying']!;
      expect(c.level, lessThanOrEqualTo(Cards.copiesToLevel.length));
      expect(c.copies, 0);
    });

    test('a mission with a target of 0 is not free', () {
      final s = GameState.fromJson({
        'missions': {
          'day': 1,
          'daily': [
            {'templateId': 'd_taps', 'target': 0},
            {'templateId': 'd_taps', 'target': -5},
          ],
        },
      });
      for (final m in s.missions.daily) {
        expect(m.target, greaterThanOrEqualTo(1));
        expect(m.done, isFalse);
      }
    });

    test('commission targets and rewards are never negative', () {
      final s = GameState.fromJson({
        'commissions': [
          {
            'seq': 1,
            'target': -10,
            'stars': -3,
            'shards': -4,
            'cards': -2,
            'durationMs': -1,
          },
        ],
      });
      final c = s.commissions.single;
      expect(c.target, greaterThanOrEqualTo(1));
      expect(c.reward.stars, 0);
      expect(c.reward.shards, 0);
      expect(c.reward.cards, 0);
      expect(c.durationMs, 0);
    });

    test('event looms are padded to the event and goals clamped', () {
      final e = GameEvents.edition(2);
      final during = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);
      final s = GameState.fromJson({
        'tutorialStep': 5,
        'event': {
          'id': e.id,
          'currency': 1e12,
          'looms': [
            {'level': 1},
          ],
          'goalsReached': 99,
          'lastMs': e.startMs,
        },
      });
      expect(s.event!.looms.length, e.looms.length);
      expect(s.event!.goalsReached, e.goals.length);
      expect(() => Engine.eventHireHelper(s, 3, during), returnsNormally);
      final long = GameState.fromJson({
        'event': {
          'id': e.id,
          'currency': 1e12,
          'looms': [
            for (var i = 0; i < 9; i++) <String, Object?>{'level': 1},
          ],
          'lastMs': e.startMs,
        },
      });
      expect(long.event!.looms.length, e.looms.length);
      expect(() => Engine.eventHireHelper(long, 3, during), returnsNormally);
    });
  });

  group('fuzzing', () {
    Object? junk(math.Random r, int depth) {
      switch (r.nextInt(depth > 2 ? 10 : 12)) {
        case 0:
          return null;
        case 1:
          return r.nextBool();
        case 2:
          return r.nextInt(1 << 32) - (1 << 31);
        case 3:
          return const [0x7FFFFFFFFFFFFFFF, -0x8000000000000000, -1, 0, 7][r
              .nextInt(5)];
        case 4:
          return const [
            double.infinity,
            double.negativeInfinity,
            double.nan,
            1e308,
            -1e308,
            1e-320,
            -0.0,
            0.5,
          ][r.nextInt(8)];
        case 5:
          return (r.nextDouble() - 0.5) * math.pow(10, r.nextInt(40));
        case 6:
          return const [
            '',
            'x',
            'lantern_2027',
            'flying',
            'inc_warm',
            'well',
            'post',
            'nightmare_run',
            'puddlemoth',
            'res_buckets',
            'merchant',
          ][r.nextInt(11)];
        case 7:
          return '${r.nextInt(1000)}';
        case 8:
          return <Object?>[];
        case 9:
          return <String, Object?>{};
        case 10:
          return [for (var i = 0; i < r.nextInt(4); i++) junk(r, depth + 1)];
        default:
          return {
            for (var i = 0; i < r.nextInt(4); i++)
              ['level', 'id', 'x', 'target'][r.nextInt(4)]: junk(r, depth + 1),
          };
      }
    }

    Object? mutate(Object? v, math.Random r, double p) {
      if (r.nextDouble() < p) return junk(r, 0);
      if (v is Map) {
        return <String, Object?>{
          for (final e in v.entries) '${e.key}': mutate(e.value, r, p),
        };
      }
      if (v is List) return [for (final e in v) mutate(e, r, p)];
      return v;
    }

    test('random junk never throws and never loads NaN or infinity', () {
      final base = _rich().toJson();
      final e = GameEvents.edition(2);
      final times = [
        t0,
        DateTime.fromMillisecondsSinceEpoch(e.startMs + 7200000),
      ];
      for (var seed = 0; seed < 400; seed++) {
        final r = math.Random(seed);
        final p = [0.05, 0.2, 0.6][seed % 3];
        final json = <String, Object?>{
          for (final e in base.entries) e.key: mutate(e.value, r, p),
        };
        final GameState s;
        try {
          s = GameState.fromJson(json);
        } catch (err) {
          fail('seed $seed: fromJson threw $err');
        }
        final numbers = _numbers(s.toJson()).toList();
        expect(
          numbers.every((n) => n.isFinite),
          isTrue,
          reason: 'seed $seed: ${s.toJson()}',
        );
        try {
          _play(s, times[seed % 2]);
        } catch (err, st) {
          fail('seed $seed: playing threw $err\n$st');
        }
      }
    });

    test('random junk text only fails with a FormatException', () {
      final r = math.Random(3);
      for (var i = 0; i < 300; i++) {
        final text = jsonEncode(_rich().toJson());
        final cut = text.substring(0, r.nextInt(text.length));
        final noisy = String.fromCharCodes([
          for (final c in text.codeUnits)
            r.nextDouble() < 0.01 ? 32 + r.nextInt(90) : c,
        ]);
        for (final t in [cut, noisy, '[]', '"x"', '12', 'null', '{}']) {
          try {
            decodeSave(t);
          } on FormatException {
            // Expected for broken text.
          } catch (err) {
            fail('$err for $t');
          }
        }
      }
    });
  });

  group('round trip', () {
    test('every field of a rich save survives', () {
      final s = _rich();
      final again = decodeSave(encodeSave(s));
      expect(again.toJson(), s.toJson());
    });

    test('every saved field differs from its default and round-trips', () {
      // A guard for new fields: each must be written by toJson, read back
      // by fromJson, and set to a non-default value here.
      final s = _rich().copyWith(
        dreamlight: 11,
        totalEarned: 12e9,
        moonstones: 14,
        dawnCount: 15,
        boostEndMs: 17,
        lastSeenMs: 18,
        installMs: 19,
        starterPackDeadlineMs: 21,
        removeAds: true,
        goldenLoom: true,
        starterPackBought: true,
        hintsSeen: {'hint'},
        tutorialStep: 3,
        nightmareTimer: 22,
        nightmareLeft: 23,
        nightmareCount: 24,
        adDay: 25,
        freeStarAdsToday: 2,
        nightmareAdsToday: 1,
        settings: const Settings(sound: false),
        commissionNextMs: 26,
        commissionSeq: 27,
        jarPoints: 4,
        moonRanks: const {'income': 2},
        highTideCycle: 28,
        autoBuyTimer: 2.5,
        stats: const Stats(
          taps: 1,
          nightmaresChased: 2,
          upgradesBought: 3,
          bestChestStreak: 4,
          levelsBought: 5,
          helpersHired: 6,
          lucidCaught: 7,
          commissionsDone: 8,
          missionsDone: 9,
          chestsClaimed: 10,
          jarsOpened: 11,
          highTides: 12,
          shardsEarned: 13,
          rareDrops: 14,
          cardLevelUps: 15,
          eventGoals: 16,
          autoBuys: 17,
          wellDraws: 19,
          deliveries: 20,
          skillsUsed: 21,
          researchDone: 22,
          lanternsLit: 23,
          momentsCaught: 24,
          stationLevels: 25,
          keepersHired: 26,
          bestWellLevel: 27,
          woven: 28,
          playSeconds: 29,
          chestRun: 30,
          bestChestRun: 31,
          weeklyChests: 32,
          perfectSpins: 33,
          luckySpins: 34,
          townNights: [1, 2, 3],
          townBestOwned: [4, 5, 6],
          townBestLevel: [7, 8, 9],
        ),
        porch: 3.5,
        unlocked: const {'well', 'post', 'market'},
        seenLessons: const {'well', 'moments'},
        research: const ResearchState(
          done: {'res_buckets'},
          activeId: 'res_satchels',
          startMs: 5,
          endMs: 9,
        ),
        moments: const MomentBoard(
          active: [
            MapMoment(
              seq: 4,
              kind: MomentKind.merchant,
              untilMs: 99,
              price: 12,
              rarity: 1,
              sinceMs: 3,
            ),
          ],
          nextMs: 77,
          seq: 4,
        ),
        stations: {
          for (final id in StationId.values)
            id: StationState(
              level: id.index + 2,
              keeper: true,
              keeperLevel: 2,
              stock: 1.5,
              carriers: 2,
              speed: 1,
              skillEndMs: 3,
              skillReadyMs: 4,
              boostEndMs: 5,
              tracks: const [1, 2, 3],
              runEndMs: 6,
              choice: 1,
              meter: 0.25,
            ),
        },
        invite: const InviteState(
          myCode: 'A',
          appliedCode: 'B',
          friendsQualified: 3,
          friendsRewarded: 2,
          inviteeGiftClaimed: true,
          codeConfirmed: true,
          firstDawnReported: true,
        ),
      );
      final json = s.toJson();
      final defaults = GameState.fromJson(const {}).toJson();
      for (final key in json.keys) {
        if (key == 'schemaVersion') continue;
        expect(
          jsonEncode(json[key]),
          isNot(jsonEncode(defaults[key])),
          reason: '$key is at its default in this test',
        );
      }
      for (final key in ['stats', 'invite']) {
        final sub = json[key]! as Map<String, Object?>;
        final def = defaults[key]! as Map<String, Object?>;
        for (final k in sub.keys) {
          expect(sub[k], isNot(def[k]), reason: '$key.$k at its default');
        }
      }
      expect(decodeSave(encodeSave(s)).toJson(), json);
    });

    test('a very large save loads quickly', () {
      final json = _rich().toJson()
        ..['grantedTokens'] = [for (var i = 0; i < 50000; i++) 'token-$i']
        ..['hintsSeen'] = [for (var i = 0; i < 5000; i++) 'hint-$i']
        ..['commissions'] = [
          for (var i = 0; i < 2000; i++)
            {'seq': i, 'town': 0, 'loom': 0, 'target': 5},
        ];
      final text = jsonEncode(json);
      final watch = Stopwatch()..start();
      final s = decodeSave(text);
      expect(s.grantedTokens.length, 50000);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(
        () => Engine.tick(s, 1, t0, const FixedRandomSource(0.5)),
        returnsNormally,
      );
    });
  });
}
