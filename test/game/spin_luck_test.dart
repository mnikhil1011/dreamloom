import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2027, 3, 10, 12);
  DateTime at(num s) => t0.add(Duration(milliseconds: (s * 1000).round()));

  /// Loom 0 has just finished a spin at [t0].
  GameState ready() {
    final g = Engine.skipTutorial(
      GameState.initial(t0.millisecondsSinceEpoch),
      t0,
    );
    return g
        .withLoom(
          0,
          const LoomState(level: 1).copyWith(doneMs: t0.millisecondsSinceEpoch),
        )
        .withStation(
          StationId.well,
          g.well.copyWith(stock: Pipeline.wellCap(g)),
        );
  }

  test('a tap within a second of ready is perfect; later or first is not', () {
    expect(Engine.tapLoom(ready(), 0, at(0.9)).looms[0].perfect, isTrue);
    expect(Engine.tapLoom(ready(), 0, at(1.1)).looms[0].perfect, isFalse);
    // The clock moved back.
    expect(Engine.tapLoom(ready(), 0, at(-5)).looms[0].perfect, isFalse);
    final never = ready().withLoom(0, const LoomState(level: 1));
    expect(Engine.tapLoom(never, 0, at(0.1)).looms[0].perfect, isFalse);
  });

  /// One spin tapped at [s] seconds: (dreams made, moonlight used, lucky).
  (double, double, bool) spin(double s) {
    var g = Engine.tapLoom(ready(), 0, at(s));
    final before = g;
    for (var t = 0; g.looms[0].running && t < 600; t++) {
      g = Engine.tick(g, 0.1, at(s + (t + 1) * 0.1), DartRandomSource(1));
    }
    return (
      g.stats.woven - before.stats.woven,
      before.well.stock - g.well.stock,
      g.looms[0].luckyMs > 0,
    );
  }

  test(
    'perfect pays +20%, lucky x5, about 1 in 25, for no extra moonlight',
    () {
      var lucky = 0;
      const n = 2000;
      for (var i = 0; i < n; i++) {
        final perfect = i.isEven;
        final s = perfect ? 0.5 : 2.0 + i * 1.3;
        final (made, used, l) = spin(s);
        if (!perfect && l) lucky++;
        final want =
            used *
            (perfect ? SpinLuck.perfectBonus : 1) *
            (l ? SpinLuck.luckyBonus : 1);
        expect(made, closeTo(want, want * 1e-9 + 1e-9));
      }
      expect(lucky / (n / 2), closeTo(1 / SpinLuck.luckyOneIn, 0.02));
    },
  );

  test('a first star by minute 2 and a first rare dream by minute 6', () {
    var g = Engine.skipTutorial(
      GameState.initial(t0.millisecondsSinceEpoch),
      t0,
    );
    int? star, dream;
    for (var t = 1; t <= 400; t++) {
      g = Engine.tick(g, 1, at(t), DartRandomSource(4));
      if (Engine.moments(
        g,
        at(t),
      ).any((m) => m.kind == MomentKind.fallingStar)) {
        star ??= t;
      }
      if (g.stats.rareDrops > 0) dream ??= t;
    }
    expect(star, inInclusiveRange(115, 125));
    expect(dream, lessThanOrEqualTo(361));
    expect(g.stats.rareDrops, 1, reason: 'only the first one is scripted');
  });
}
