import 'dart:math' as math;

import '../../config/stations.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/islands.dart';
import '../../config/night_pass.dart';
import '../../config/tuning.dart';
import '../../config/offers.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/offers_state.dart';
import 'dunes.dart';
import 'engine.dart';
import 'launch.dart';
import 'seeded.dart';
import 'stargarden.dart';

/// The optional rewarded offers: which are open, their limits, and what
/// they pay. The reward is granted only after the ad was earned (or at
/// once with Remove ads), by the controller.
abstract final class OfferRules {
  static OffersState _today(GameState s, DateTime now) {
    final today = localDayIndex(now);
    final o = s.offers;
    // A clock set back keeps the counts, like the other daily limits.
    return today <= o.day
        ? o
        : o.copyWith(day: today, used: const {}, total: 0);
  }

  static String key(AdPlacement kind, [String? what]) =>
      what == null ? kind.name : '${kind.name}:$what';

  /// Nothing comes by itself in the first minutes of play.
  static bool settled(GameState s) =>
      s.tutorialStep >= GameState.tutorialDone &&
      s.stats.playSeconds >= Offers.quietSeconds;

  /// Enough ads for one sitting. With Remove ads there are none to count.
  /// The day has its own end.
  static bool enough(GameState s, DateTime now) =>
      !s.removeAds &&
      (s.offers.session >= Offers.perSession ||
          usedToday(s, now, _ads) >= Offers.dailyCeiling);

  /// Whether that end is the day's, not only this sitting's.
  static bool doneToday(GameState s, DateTime now) =>
      !s.removeAds && usedToday(s, now, _ads) >= Offers.dailyCeiling;

  /// An ad was watched to its end.
  static GameState watched(GameState s, DateTime now) {
    final next = stamp(s, now, _ads);
    return next.copyWith(
      offers: next.offers.copyWith(session: next.offers.session + 1),
    );
  }

  static const _ads = 'ads';

  /// No ad came in time: the gift is on us, [Offers.onUsPerDay] times a day.
  /// Null when that is used up.
  static GameState? onUs(GameState s, DateTime now) {
    final o = _today(s, now);
    final n = o.used[_onUs] ?? 0;
    return n >= Offers.onUsPerDay
        ? null
        : s.copyWith(
            offers: o.copyWith(
              used: Map.unmodifiable({...o.used, _onUs: n + 1}),
            ),
          );
  }

  static const _onUs = 'onUs';

  static int usedToday(GameState s, DateTime now, String key) =>
      _today(s, now).used[key] ?? 0;

  /// Notes that [key] was used today; no ad and no limit of the offers.
  static GameState stamp(GameState s, DateTime now, String key) {
    final o = _today(s, now);
    return s.copyWith(
      offers: o.copyWith(
        used: Map.unmodifiable({...o.used, key: (o.used[key] ?? 0) + 1}),
      ),
    );
  }

  /// Back after [away]: a new sitting, unless it was only a moment.
  static GameState sitDown(GameState s, Duration away) =>
      s.offers.session == 0 || away.abs() < Offers.sessionGap
      ? s
      : s.copyWith(offers: s.offers.copyWith(session: 0));

  /// How often this can still be taken today.
  static int left(GameState s, DateTime now, AdPlacement kind, [String? what]) {
    if (enough(s, now)) return 0;
    return owed(s, now, kind, what);
  }

  /// The same for an ad that was just watched: it may have been the last of
  /// the sitting, and what it promised is still paid.
  static int owed(GameState s, DateTime now, AdPlacement kind, [String? what]) {
    if (Offers.asked.contains(kind) || kind == AdPlacement.nightmare
        ? s.tutorialStep < GameState.tutorialDone
        : !settled(s)) {
      return 0;
    }
    if (kind == AdPlacement.nightmare) {
      return math.max(
        0,
        Balance.nightmareAdsPerDay - Engine.rollAdDay(s, now).nightmareAdsToday,
      );
    }
    final o = _today(s, now);
    if (o.total >= Offers.dailyCeiling) return 0;
    return math.max(
      0,
      math.min(
        Offers.dailyCeiling - o.total,
        (Offers.perDay[kind] ?? 0) - (o.used[key(kind, what)] ?? 0),
      ),
    );
  }

  /// Counts one offer taken by rules of their own (nights.dart).
  static GameState count(
    GameState s,
    DateTime now,
    AdPlacement kind, [
    String? what,
  ]) => _count(s, now, kind, what);

  static GameState _count(
    GameState s,
    DateTime now,
    AdPlacement kind,
    String? what, {
    int by = 1,
    bool ceiling = true,
  }) {
    if (kind == AdPlacement.nightmare) {
      final rolled = Engine.rollAdDay(s, now);
      return rolled.copyWith(nightmareAdsToday: rolled.nightmareAdsToday + by);
    }
    final o = _today(s, now);
    final k = key(kind, what);
    return s.copyWith(
      offers: o.copyWith(
        used: Map.unmodifiable({
          ...o.used,
          k: math.min(99, (o.used[k] ?? 0) + by),
        }),
        total: ceiling ? o.total + 1 : null,
      ),
    );
  }

  // --------------------------------------------------------- open strips

  static GameState _open(GameState s, Offer offer) => s.copyWith(
    offers: s.offers.copyWith(
      open: List.unmodifiable([
        for (final o in s.offers.open)
          if (o.kind != offer.kind || o.island != offer.island) o,
        offer,
      ]),
    ),
  );

  static GameState _offer(
    GameState s,
    DateTime now,
    AdPlacement kind,
    Map<String, double> gift, [
    IslandId? island,
  ]) {
    if (gift.isEmpty || left(s, now, kind, island?.name) <= 0) return s;
    return _open(
      s,
      Offer(
        kind: kind,
        island: island,
        untilMs: now.millisecondsSinceEpoch + Offers.openSeconds[kind]! * 1000,
        gift: Map.unmodifiable(gift),
      ),
    );
  }

  /// Hours of 2x from ads still open today.
  static int boostsLeft(GameState s, DateTime now) => math.max(
    0,
    Balance.boostAdsPerDay - (_today(s, now).used[key(AdPlacement.boost)] ?? 0),
  );

  static GameState countBoost(GameState s, DateTime now) =>
      _count(s, now, AdPlacement.boost, null, ceiling: false);

  /// Its time starts again (it waited behind the haul).
  static GameState renewHarvest(GameState s, IslandId island, DateTime now) {
    for (final o in s.offers.open) {
      if (o.kind == AdPlacement.islandHarvest && o.island == island) {
        return _offer(s, now, o.kind, o.gift, island);
      }
    }
    return s;
  }

  /// The one offer to show in [place] now (null is the town): never two
  /// at once.
  static Offer? showing(GameState s, IslandId? place, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    Offer? best;
    for (final o in s.offers.open) {
      if (o.island != place || o.untilMs <= ms) continue;
      if (left(s, now, o.kind, o.island?.name) <= 0) continue;
      if (best == null || _rank(o.kind) < _rank(best.kind)) best = o;
    }
    return best;
  }

  static int _rank(AdPlacement kind) => switch (kind) {
    AdPlacement.dreamVisitor => 1,
    AdPlacement.nightmare => 2,
    _ => 3,
  };

  /// "Not now". A harvest isn't asked about again that day.
  static GameState decline(GameState s, Offer offer, DateTime now) {
    final next = _close(s, offer);
    return offer.kind == AdPlacement.islandHarvest
        ? _count(next, now, offer.kind, offer.island?.name, ceiling: false)
        : next;
  }

  static GameState _close(GameState s, Offer offer) => s.copyWith(
    offers: s.offers.copyWith(
      open: List.unmodifiable([
        for (final o in s.offers.open)
          if (o.kind != offer.kind ||
              o.island != offer.island ||
              o.untilMs != offer.untilMs)
            o,
      ]),
    ),
  );

  /// Whether [offer] is still there to be taken.
  static bool isOpen(GameState s, Offer offer) => s.offers.open.any(
    (o) =>
        o.kind == offer.kind &&
        o.island == offer.island &&
        o.untilMs == offer.untilMs,
  );

  /// Pays [offer] once: the strip may have run out while its ad played,
  /// the reward is still owed.
  static GameState take(GameState s, Offer offer, DateTime now) {
    if (owed(s, now, offer.kind, offer.island?.name) <= 0) return s;
    final next = _count(_close(s, offer), now, offer.kind, offer.island?.name);
    return give(next, offer.gift, now);
  }

  /// Grants a gift by reward id.
  static GameState give(GameState s, Map<String, double> gift, DateTime now) {
    var next = s;
    final seed = Seeded.hash(
      s.offers.visits,
      s.offers.total,
      localDayIndex(now),
    );
    for (final MapEntry(key: id, value: v) in gift.entries) {
      final n = v.round();
      final sea = next.islands.sea;
      final garden = next.islands.garden;
      final dunes = next.islands.dunes;
      next = switch (id) {
        'stars' => next.copyWith(stars: next.stars + n),
        'shards' => Rewards.addShards(next, n),
        'cards' => Rewards.grant(next, Reward(cards: n), seed),
        'rare' => Rewards.grant(
          next,
          Reward(cards: n, cardRarity: Rarity.rare),
          seed,
        ),
        'minutes' => Engine.addEarnings(next, income(next, v, now)),
        'double' => Engine.addBoost(next, now, v / 60, most: Engine.boostCap),
        'glow' => next.copyWith(
          islands: next.islands.copyWith(
            sea: sea.copyWith(
              deepglow: sea.deepglow + v,
              lifetimeGlow: sea.lifetimeGlow + v,
            ),
          ),
        ),
        'dust' => next.copyWith(
          islands: next.islands.copyWith(
            garden: garden.copyWith(
              dust: garden.dust + v,
              lifetimeDust: garden.lifetimeDust + v,
            ),
          ),
        ),
        'fruit' => next.copyWith(
          islands: next.islands.copyWith(
            garden: garden.copyWith(fruit: garden.fruit + n),
          ),
        ),
        'sand' => next.copyWith(
          islands: next.islands.copyWith(
            dunes: dunes.copyWith(
              sand: dunes.sand + v,
              lifetimeSand: dunes.lifetimeSand + v,
            ),
          ),
        ),
        _ when id.startsWith('pearl') => next.copyWith(
          islands: next.islands.copyWith(
            sea: sea.copyWith(
              pearls: List.unmodifiable([
                for (final (g, have) in sea.pearls.indexed)
                  id == 'pearl$g' ? have + n : have,
              ]),
            ),
          ),
        ),
        _ => next,
      };
    }
    return next;
  }

  /// What the gift [kind] holds. The dreamlight starts small and is whole
  /// after an hour of play (2.0): it would skip the first evening.
  static Map<String, double> held(GameState s, AdPlacement kind) {
    final all = Offers.gifts[kind]!;
    final minutes = all['minutes'];
    return minutes == null
        ? all
        : {
            ...all,
            'minutes': (s.stats.playSeconds / 3600 * minutes)
                .clamp(Offers.leastGiftMinutes, minutes)
                .floorToDouble(),
          };
  }

  /// [minutes] of the town's income.
  static double income(GameState s, double minutes, DateTime now) =>
      Engine.rewardIncome(s, now) * minutes * 60;

  // ---------------------------------------------------- what opens them

  /// After the daily chest: the same again.
  static GameState afterChest(GameState s, ChestStatus chest, DateTime now) {
    final cards = Engine.chestCards(chest);
    return _offer(s, now, AdPlacement.dailyChest, {
      if (chest.stars > 0) 'stars': chest.stars.toDouble(),
      if (chest.minutes > 0) 'minutes': chest.minutes.toDouble(),
      if (chest.shards > 0) 'shards': chest.shards.toDouble(),
      if (cards.cards > 0 && Engine.chestHasCards(s, now))
        (cards.cardRarity == Rarity.rare ? 'rare' : 'cards'): cards.cards
            .toDouble(),
    });
  }

  /// After chasing a nightmare off by hand.
  static GameState afterNightmare(GameState s, DateTime now) => _offer(
    s,
    now,
    AdPlacement.nightmare,
    {'minutes': Balance.nightmareAdRewardSeconds / 60},
  );

  /// After a harvest on [island]: what it brought, once more.
  static GameState afterHarvest(
    GameState before,
    GameState after,
    IslandId island,
    DateTime now,
  ) {
    final gift = harvestOf(before, after, island);
    return gift.isEmpty
        ? after
        : _offer(after, now, AdPlacement.islandHarvest, gift, island);
  }

  static Map<String, double> harvestOf(
    GameState before,
    GameState after,
    IslandId island,
  ) {
    final a = before.islands;
    final b = after.islands;
    switch (island) {
      case IslandId.sleepsea:
        final gain = [
          for (var g = 0; g < b.sea.pearls.length; g++)
            math.max(0, b.sea.pearls[g] - a.sea.pearls[g]),
        ];
        if (gain.fold(0, (n, v) => n + v) < Offers.harvestMin) return const {};
        return {
          for (final (g, n) in gain.indexed)
            if (n > 0) 'pearl$g': n.toDouble(),
        };
      case IslandId.stargarden:
        if (b.garden.harvests - a.garden.harvests < Offers.harvestMin) {
          return const {};
        }
        return {
          'dust': b.garden.lifetimeDust - a.garden.lifetimeDust,
          if (b.garden.fruit > a.garden.fruit)
            'fruit': (b.garden.fruit - a.garden.fruit).toDouble(),
        };
      case IslandId.dunes:
        if (b.dunes.loads - a.dunes.loads < 2) return const {};
        return {'sand': b.dunes.lifetimeSand - a.dunes.lifetimeSand};
    }
  }

  // ------------------------------------------------------------ visitor

  static double _visitGap(GameState s) {
    final early = s.stats.playSeconds < Offers.visitorEarlySeconds;
    final from = early ? Offers.visitorEarlyMin : Offers.visitorMinMinutes;
    final to = early ? Offers.visitorEarlyMax : Offers.visitorMaxMinutes;
    final roll = Seeded.unit(s.installMs & 0x7FFFFFFF, s.offers.visits, 31);
    return 60 * Tuning.visitorPace.value * (from + roll * (to - from));
  }

  /// Drops what has run out and sends the next visitor.
  static GameState tick(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    var next = s;
    // Run out, or opened while the clock was ahead.
    bool gone(Offer o) =>
        o.untilMs <= ms ||
        o.untilMs > ms + (Offers.openSeconds[o.kind] ?? 0) * 1000;
    if (s.offers.open.any(gone)) {
      next = s.copyWith(
        offers: s.offers.copyWith(
          open: List.unmodifiable(s.offers.open.where((o) => !gone(o))),
        ),
      );
    }
    if (!settled(next)) return next;
    final play = next.stats.playSeconds;
    final o = next.offers;
    if (o.nextVisit == 0) {
      return next.copyWith(
        offers: o.copyWith(nextVisit: play + _visitGap(next)),
      );
    }
    // Only in the town, and never while something else is offered there.
    if (play < o.nextVisit ||
        next.islands.place != null ||
        showing(next, null, now) != null ||
        left(next, now, AdPlacement.dreamVisitor) <= 0) {
      return next;
    }
    var gift = Offers.visitorGifts[o.visits % Offers.visitorGifts.length];
    // Helper cards come into the game on day 3; a full boost takes no more.
    if (gift.containsKey('cards') && !Engine.chestHasCards(next, now) ||
        gift.containsKey('double') && !Engine.canAddBoost(next, now)) {
      gift = Offers.visitorGifts.first;
    }
    next = _offer(next, now, AdPlacement.dreamVisitor, gift);
    next = next.copyWith(
      offers: next.offers.copyWith(visits: next.offers.visits + 1),
    );
    return next.copyWith(
      offers: next.offers.copyWith(nextVisit: play + _visitGap(next)),
    );
  }

  // ------------------------------------------------- buttons, not strips

  /// Whether half an hour less would bring something sooner on [island].
  static bool speedHelps(GameState s, IslandId island, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final g = s.islands.garden;
    return switch (island) {
      IslandId.sleepsea => s.islands.sea.trips.any(
        (t) => t != null && t.endMs > ms,
      ),
      IslandId.stargarden =>
        (g.run?.endMs ?? 0) > ms ||
            g.crosses.any((c) => c != null && c.endMs > ms) ||
            [
              for (var i = 0; i < g.plots.length; i++)
                GardenRules.left(g, i, now) > Duration.zero,
            ].any((v) => v),
      IslandId.dunes => s.islands.dunes.caravans.any(
        (c) => c.out && c.endMs > ms,
      ),
    };
  }

  static bool canSpeedUp(GameState s, IslandId island, DateTime now) =>
      s.islands.visited.contains(island) &&
      left(s, now, AdPlacement.islandSpeed, island.name) > 0 &&
      speedHelps(s, island, now);

  static GameState speedUp(GameState s, IslandId island, DateTime now) {
    if (owed(s, now, AdPlacement.islandSpeed, island.name) <= 0) return s;
    return DunesRules.passTime(
      _count(s, now, AdPlacement.islandSpeed, island.name),
      island,
      Offers.speedMinutes * 60000,
      now,
    );
  }

  // --------------------------------------------- whenever the player likes

  /// Whether [kind] of [Offers.gifts] can be had now.
  static bool canAsk(GameState s, AdPlacement kind, DateTime now) =>
      left(s, now, kind) > 0 &&
      (kind != AdPlacement.cardGift || Engine.chestHasCards(s, now));

  static GameState ask(GameState s, AdPlacement kind, DateTime now) =>
      owed(s, now, kind) <= 0
      ? s
      : give(_count(s, now, kind, null), held(s, kind), now);

  // ------------------------------------------- what a price is short of

  /// Whether an ad may pay the rest of [cost]: only a little is missing.
  static bool canFill(GameState s, double cost, DateTime now) {
    final missing = cost - s.dreamlight;
    return missing > 0 &&
        missing <= income(s, Offers.fillMinutes, now) &&
        left(s, now, AdPlacement.fillGap) > 0;
  }

  /// Pays it after the ad: the income of a few seconds may have come
  /// meanwhile, but never less than what was shown is missing.
  static GameState fill(GameState s, double cost, DateTime now) {
    if (owed(s, now, AdPlacement.fillGap) <= 0) return s;
    final missing = cost - s.dreamlight;
    final next = _count(s, now, AdPlacement.fillGap, null);
    return missing <= 0 ? next : Engine.addEarnings(next, missing * (1 + 1e-9));
  }

  // ------------------------------------------------ points of the pass

  static bool canPass(GameState s, DateTime now) =>
      PassRules.running(s) &&
      s.launch.pass.points < NightPass.points &&
      left(s, now, AdPlacement.passPoints) > 0;

  static GameState passPoints(GameState s, DateTime now) =>
      owed(s, now, AdPlacement.passPoints) <= 0
      ? s
      : PassRules.add(
          _count(s, now, AdPlacement.passPoints, null),
          Offers.passPoints,
        );

  // ---------------------------------------------------------------- rush

  static bool canRush(GameState s, StationId id, DateTime now) =>
      StationRules.canUseSkill(s, id, now) &&
      left(s, now, AdPlacement.rush) > 0;

  static GameState rush(GameState s, StationId id, DateTime now) =>
      canRush(s, id, now)
      ? StationRules.useSkill(_count(s, now, AdPlacement.rush, null), id, now)
      : s;

  /// The building whose rush would bring the next buy sooner: the slowest,
  /// while that buy is a few minutes away.
  static StationId? rushHelps(GameState s, DateTime now) {
    if (owed(s, now, AdPlacement.rush) <= 0) return null;
    final wait = GoalRules.waitSeconds(s, now);
    if (wait == null ||
        wait < Offers.rushGlowFrom ||
        wait > Offers.rushGlowTo) {
      return null;
    }
    final slow = Engine.stationRates(TapRules.still(s), now).bottleneck;
    return canRush(s, slow, now) ? slow : null;
  }

  /// Luma's present: the first hour of 2x is free, at the first press of
  /// its button, so everyone sees what it does before an ad is asked for.
  static bool giftReady(GameState s) =>
      s.tutorialStep >= GameState.tutorialDone &&
      !s.hintsSeen.contains(Offers.giftHint);

  static GameState gift(GameState s, DateTime now) {
    if (!giftReady(s) || !Engine.canAddBoost(s, now)) return s;
    return Engine.addBoost(
      Engine.markHint(s, Offers.giftHint),
      now,
      Offers.giftHours,
    );
  }

  /// One more play of a limited minigame with none left.
  static bool canAddPlay(GameState s, String id, DateTime now) =>
      left(s, now, AdPlacement.minigamePlay, id) > 0 &&
      s.minigame(id).built &&
      MinigameRules.playsLeft(s, id, now) == 0 &&
      !MinigameRules.inProgress(s, id, now);

  static String _gemPlays(String id) => 'gemPlay:$id';

  /// What the next play costs in gems; null while there is another way to
  /// play, or when today's are used up.
  static int? playGems(GameState s, String id, DateTime now) {
    if (!s.minigame(id).built ||
        MinigameRules.playsLeft(s, id, now) != 0 ||
        MinigameRules.inProgress(s, id, now) ||
        canAddPlay(s, id, now)) {
      return null;
    }
    return Offers.playGems.elementAtOrNull(
      _today(s, now).used[_gemPlays(id)] ?? 0,
    );
  }

  static GameState buyPlay(GameState s, String id, DateTime now) {
    final gems = playGems(s, id, now);
    if (gems == null || gems > s.stars) return s;
    return MinigameRules.addPlay(
      stamp(s.copyWith(stars: s.stars - gems), now, _gemPlays(id)),
      id,
      now,
    );
  }

  static GameState addPlay(GameState s, String id, DateTime now) {
    if (owed(s, now, AdPlacement.minigamePlay, id) <= 0) return s;
    return MinigameRules.addPlay(
      _count(s, now, AdPlacement.minigamePlay, id),
      id,
      now,
    );
  }
}
