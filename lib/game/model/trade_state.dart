/// Saved state of the trade ring (1.9).
library;

import 'dart:math' as math;

import '../../config/trade.dart';
import 'content_state.dart';

class TradeState {
  const TradeState({
    this.stock = _zero,
    this.levels = _none,
    this.seen = _unseen,
    this.made = _zero,
  });

  static const List<double> _zero = [0, 0, 0, 0];
  static const List<int> _none = [0, 0, 0, 0];
  static const List<int> _unseen = [-1, -1, -1, -1];

  /// Goods in the boat's hold, by [TradeGood]. Parts of one count too.
  final List<double> stock;

  /// Landmark levels, in the order of `Trade.landmarks`.
  final List<int> levels;

  /// What had been done in each place when its goods were last counted; -1
  /// before the first count.
  final List<int> seen;

  /// Every good ever made (requests count from here).
  final List<double> made;

  int have(TradeGood g) => stock[g.index].floor();

  TradeState copyWith({
    List<double>? stock,
    List<int>? levels,
    List<int>? seen,
    List<double>? made,
  }) => TradeState(
    stock: stock ?? this.stock,
    levels: levels ?? this.levels,
    seen: seen ?? this.seen,
    made: made ?? this.made,
  );

  /// [n] more of [g].
  TradeState plus(TradeGood g, double n) => copyWith(
    stock: _with(stock, g.index, stock[g.index] + n),
    made: _with(made, g.index, made[g.index] + math.max(0, n)),
  );

  TradeState sawIn(TradeGood g, int done) =>
      copyWith(seen: _with(seen, g.index, done));

  static List<T> _with<T>(List<T> l, int i, T v) =>
      List.unmodifiable([for (var k = 0; k < l.length; k++) k == i ? v : l[k]]);

  /// Pays [cost] of [g] for the next level of landmark [i].
  TradeState raised(int i, TradeGood g, int cost) => copyWith(
    stock: _with(stock, g.index, math.max(0, stock[g.index] - cost)),
    levels: _with(levels, i, levels[i] + 1),
  );

  Map<String, Object?> toJson() => {
    'stock': stock,
    'levels': levels,
    'seen': seen,
    'made': made,
  };

  factory TradeState.fromJson(Map<String, Object?> json) {
    List<T> read<T>(String key, T Function(Object? v) one) {
      final raw = json[key];
      return List.unmodifiable([
        for (var i = 0; i < TradeGood.values.length; i++)
          one(raw is List && i < raw.length ? raw[i] : null),
      ]);
    }

    return TradeState(
      stock: read('stock', readAmount),
      levels: read('levels', (v) => readIntIn(v, 0, Trade.maxLevel)),
      seen: read('seen', (v) => math.max(-1, readInt(v, -1))),
      made: read('made', readAmount),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TradeState &&
      _same(other.stock, stock) &&
      _same(other.levels, levels) &&
      _same(other.seen, seen) &&
      _same(other.made, made);

  static bool _same(List<Object> a, List<Object> b) {
    if (identical(a, b)) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(stock),
    Object.hashAll(levels),
    Object.hashAll(seen),
    Object.hashAll(made),
  );
}
