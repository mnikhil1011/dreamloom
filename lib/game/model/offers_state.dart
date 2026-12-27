/// Saved state of the optional rewarded offers (1.6 launch).
library;

import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/islands.dart';
import '../../config/offers.dart';
import 'content_state.dart';

/// Something the player may take now: what it gives is fixed when it
/// opens, so the words on it are always what is paid.
class Offer {
  const Offer({
    required this.kind,
    required this.untilMs,
    required this.gift,
    this.island,
  });

  final AdPlacement kind;

  /// Where it shows; null is the town.
  final IslandId? island;
  final int untilMs;

  /// Reward id -> amount (see OfferRules.give).
  final Map<String, double> gift;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'island': island?.name,
    'untilMs': untilMs,
    'gift': gift,
  };

  static Offer? fromJson(Map<String, Object?> m) {
    final kind = AdPlacement.values.asNameMap()[readString(m['kind'])];
    final gift = <String, double>{
      for (final e in readMap(m['gift']).entries)
        if (readAmount(e.value) > 0) e.key: readAmount(e.value),
    };
    if (kind == null || gift.isEmpty) return null;
    return Offer(
      kind: kind,
      island: IslandId.values.asNameMap()[readString(m['island'])],
      untilMs: readCount(m['untilMs']),
      gift: Map.unmodifiable(gift),
    );
  }
}

class OffersState {
  const OffersState({
    this.day = -1,
    this.used = const {},
    this.total = 0,
    this.session = 0,
    this.nextVisit = 0,
    this.visits = 0,
    this.blessed = 0,
    this.open = const [],
  });

  /// The local day the counts belong to.
  final int day;

  /// Offer key -> times taken today.
  final Map<String, int> used;

  /// All of them together today.
  final int total;

  /// Ads watched in this sitting.
  final int session;

  /// Play time (Stats.playSeconds) at which the next visitor comes; 0 =
  /// not planned yet.
  final double nextVisit;
  final int visits;

  /// Moonstones the Dawn blessings gave so far: they come on top of what
  /// the Dawns pay.
  final int blessed;

  /// What can be taken now, at most one of a kind in a place.
  final List<Offer> open;

  OffersState copyWith({
    int? day,
    Map<String, int>? used,
    int? total,
    int? session,
    double? nextVisit,
    int? visits,
    int? blessed,
    List<Offer>? open,
  }) => OffersState(
    day: day ?? this.day,
    used: used ?? this.used,
    total: total ?? this.total,
    session: session ?? this.session,
    nextVisit: nextVisit ?? this.nextVisit,
    visits: visits ?? this.visits,
    blessed: blessed ?? this.blessed,
    open: open ?? this.open,
  );

  Map<String, Object?> toJson() => {
    'day': day,
    'used': used,
    'total': total,
    'session': session,
    'nextVisit': nextVisit,
    'visits': visits,
    'blessed': blessed,
    'open': [for (final o in open) o.toJson()],
  };

  factory OffersState.fromJson(Map<String, Object?> json) => OffersState(
    day: readInt(json['day'], -1),
    used: Map.unmodifiable({
      for (final e in readMap(json['used']).entries.take(40))
        e.key: readIntIn(e.value, 0, 99),
    }),
    total: math.min(readCount(json['total']), Offers.dailyCeiling),
    session: readIntIn(json['session'], 0, 99),
    nextVisit: readAmount(json['nextVisit']),
    visits: readCount(json['visits']),
    blessed: readCount(json['blessed']),
    open: List.unmodifiable([
      for (final m in readMaps(json['open']).take(8)) ?Offer.fromJson(m),
    ]),
  );
}
