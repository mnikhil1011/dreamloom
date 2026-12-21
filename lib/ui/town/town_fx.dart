import '../../game/model/game_state.dart';
import 'town_world.dart';

/// Something that just happened in town and is being celebrated.
enum FxKind { build, grow, levelUp, milestone, helper, upgrade, tap }

class TownFx {
  const TownFx(this.kind, this.loom, this.start);

  final FxKind kind;
  final int loom;

  /// Scene clock (seconds) when it started.
  final double start;

  double get duration => switch (kind) {
    FxKind.build => 2.0,
    FxKind.grow => 1.2,
    FxKind.levelUp => 0.6,
    FxKind.milestone => 1.6,
    FxKind.helper => 1.2,
    FxKind.upgrade => 1.2,
    FxKind.tap => 0.35,
  };

  bool aliveAt(double t) => t - start < duration;

  /// What changed between two looks at the looms, as effects starting at
  /// [now]. A drop in levels is a Dawn reset and is not celebrated.
  static List<TownFx> diff(List<LoomState> a, List<LoomState> b, double now) {
    final out = <TownFx>[];
    for (var i = 0; i < b.length && i < a.length; i++) {
      final p = a[i];
      final n = b[i];
      if (n.level < p.level) continue;
      if (!p.owned && n.owned) {
        out.add(TownFx(FxKind.build, i, now));
      } else if (TownWorld.milestones(n.level) >
          TownWorld.milestones(p.level)) {
        // A bigger building goes up at the big milestones.
        if (TownWorld.tier(n.level) > TownWorld.tier(p.level)) {
          out.add(TownFx(FxKind.grow, i, now));
        }
        out.add(TownFx(FxKind.milestone, i, now));
      } else if (n.level > p.level) {
        out.add(TownFx(FxKind.levelUp, i, now));
      }
      if (!p.hasHelper && n.hasHelper) out.add(TownFx(FxKind.helper, i, now));
      if (n.upgrades > p.upgrades) out.add(TownFx(FxKind.upgrade, i, now));
    }
    return out;
  }
}
