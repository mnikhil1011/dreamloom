import '../../config/folk.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../../core/i18n.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/folk.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/saga.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/stargarden.dart';
import '../../game/engine/trade.dart';
import '../../game/model/game_state.dart';
import '../widgets/content_widgets.dart';

/// What the world map says about one place: its line, and how many things
/// wait there (the Islands button's badge adds them up).
class PlaceStatus {
  const PlaceStatus(this.line, {this.ready = 0});

  final String line;
  final int ready;

  /// The dream town for a null [id].
  static PlaceStatus of(GameState g, IslandId? id, DateTime now) =>
      _people(g, id, now, _of(g, id, now));

  /// Somebody there who has a story or wants to say thanks comes first.
  static PlaceStatus _people(
    GameState g,
    IslandId? id,
    DateTime now,
    PlaceStatus s,
  ) {
    final story = SagaRules.waitsAt(g, id);
    final ms = now.millisecondsSinceEpoch;
    final thanks = [
      for (final f in Folk.values)
        if (FolkBook.of(f).home == id && FolkRules.mood(g, f, ms) == Mood.ready)
          f,
    ];
    if (!story && thanks.isEmpty) return s;
    return PlaceStatus(
      story
          ? tr('{0} has a story for you', [
              tr(FolkBook.of(SagaRules.waiting(g)!.teller!).name),
            ])
          : tr('{0} wants to thank you', [tr(FolkBook.of(thanks.first).name)]),
      ready: s.ready + thanks.length + (story ? 1 : 0),
    );
  }

  static PlaceStatus _of(GameState g, IslandId? id, DateTime now) {
    if (id == null) {
      final claims = Claimables.of(g).journal;
      if (claims > 0) {
        return PlaceStatus(
          claims == 1
              ? '1 reward to claim'
              : tr('{0} rewards to claim', [claims]),
          ready: claims,
        );
      }
      final income = Engine.stationRates(g, now, automatedOnly: true).income;
      return PlaceStatus(tr('Making {0} a second', [formatNumber(income)]));
    }
    final def = Islands.of(id);
    return switch (IslandRules.stage(g, id, now)) {
      IslandStage.hidden => const PlaceStatus('Somewhere past the mist…'),
      IslandStage.teaser => PlaceStatus(def.teaser),
      IslandStage.ready => const PlaceStatus(
        'Ready for a first visit!',
        ready: 1,
      ),
      IslandStage.open => _landmark(g, id, switch (id) {
        IslandId.sleepsea => _sea(g, now),
        IslandId.stargarden => _garden(g, now),
        IslandId.dunes => _dunes(g, now),
      }),
    };
  }

  /// The landmark's next light, when nothing else there is ready.
  static PlaceStatus _landmark(GameState g, IslandId id, PlaceStatus s) {
    if (!TradeRules.canRaise(g, id)) return s;
    return PlaceStatus(
      s.ready > 0
          ? s.line
          : tr('{0} can shine brighter', [tr(Trade.landmarkOf(id).name)]),
      ready: s.ready + 1,
    );
  }

  /// The Sleepsea's news, the most pressing first.
  static PlaceStatus _sea(GameState g, DateTime now) {
    final s = SeaRules.of(SeaRules.advance(g, now));
    final ready = SeaRules.waiting(g, now);
    final back = SeaRules.tripsBack(s, now);
    final line = back == 1
        ? 'A diver is back with pearls'
        : back > 1
        ? tr('{0} divers are back with pearls', [back])
        : SeaRules.reefFull(s)
        ? 'The reef is full: collect it'
        : s.tides > 0
        ? 'The tide is in: a free dive'
        : tr('Making {0} deepglow a second', [
            formatRate(SeaRules.glowRate(s)),
          ]);
    return PlaceStatus(line, ready: ready);
  }

  static PlaceStatus _garden(GameState g, DateTime now) {
    final s = GardenRules.of(GardenRules.advance(g, now));
    final n = GardenRules.ready(s, now);
    final grown = [
      for (var i = 0; i < s.crosses.length; i++)
        if (GardenRules.crossDone(s, i, now)) i,
    ].isNotEmpty;
    final line = grown
        ? 'Something new grew in the Pollinator'
        : GardenRules.runBack(s, now)
        ? 'Ondo is back with seeds'
        : n == 1
        ? '1 star is ripe'
        : n > 1
        ? tr('{0} stars are ripe', [n])
        : GardenRules.shower(now)
        ? 'Stars are falling today!'
        : tr('{0} stars are growing', [
            s.plots.where((p) => p.kind != null).length,
          ]);
    return PlaceStatus(line, ready: GardenRules.waiting(g, now));
  }

  static PlaceStatus _dunes(GameState g, DateTime now) {
    final s = DunesRules.of(DunesRules.advance(g, now));
    final n = DunesRules.allWaiting(s, now);
    final line = n == 1
        ? 'A caravan is back with a load'
        : n > 1
        ? tr('{0} loads wait at the market', [n])
        : s.contracts.any((c) => c?.done ?? false)
        ? 'A contract is ready to claim'
        : DunesRules.findWaits(s, now)
        ? 'Something glints where a storm passed'
        : s.bank >= DunesRules.bankCap(s)
        ? 'The Great Hourglass is full'
        : tr('{0} caravans on the road', [
            s.caravans.where((c) => c.out).length,
          ]);
    return PlaceStatus(line, ready: DunesRules.waiting(g, now));
  }

  /// Things waiting anywhere but where the player is.
  static int elsewhere(GameState g, DateTime now) => [null, ...IslandId.values]
      .where((id) => id != g.islands.place)
      .fold(
        // The Great Loom is on the map itself.
        TradeRules.waiting(g, null) + (SagaRules.tells(g, null) ? 1 : 0),
        (a, id) => a + of(g, id, now).ready,
      );

  /// The other place with the most waiting, if anything waits.
  static ({IslandId? id})? busiest(GameState g, DateTime now) {
    ({IslandId? id})? best;
    var most = 0;
    for (final id in [null, ...IslandId.values]) {
      if (id == g.islands.place) continue;
      if (id != null && !IslandRules.canTravel(g, id, now)) continue;
      final n = of(g, id, now).ready;
      if (n > most) {
        most = n;
        best = (id: id);
      }
    }
    return best;
  }
}
