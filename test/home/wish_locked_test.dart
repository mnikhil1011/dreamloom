import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/hud.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// QA (1.4 playtest): from the Loomworks (8 min) to the Request Board
/// (25 min) the wish chip said "Finish a dream commission", which nobody
/// could do yet: commissions only arrive once the board is open.
void main() {
  Mission mission(MissionMetric metric, {double progress = 0}) {
    final t = MissionPool.daily.firstWhere((t) => t.metric == metric);
    return Mission(templateId: t.id, target: t.target, progress: progress);
  }

  GameState withDaily(List<Mission> daily, Set<String> unlocked) {
    final g = freshGame();
    return g.copyWith(
      unlocked: {'well', 'loom', 'post', 'works', ...unlocked},
      missions: g.missions.copyWith(daily: daily),
    );
  }

  final commission = mission(MissionMetric.commissionsDone);
  final lucid = mission(MissionMetric.lucidCaught);
  final levels = mission(MissionMetric.levelsBought);
  final levelsWish = 'Wish: ${MissionRules.describe(levels)}';

  test('a wish whose place is still locked is passed over', () {
    expect(tonightsWish(withDaily([commission, levels], {})), levelsWish);
    expect(tonightsWish(withDaily([lucid, levels], {})), levelsWish);
    expect(tonightsWish(withDaily([commission], {})), isNull);
  });

  test('it shows once the place is open', () {
    expect(
      tonightsWish(withDaily([commission, levels], {'board'})),
      'Wish: Finish a dream commission',
    );
    expect(
      tonightsWish(withDaily([lucid, levels], {'lantern'})),
      'Wish: Catch a lucid moment',
    );
  });

  test('a finished wish can always be claimed', () {
    final done = mission(MissionMetric.commissionsDone, progress: 1);
    expect(tonightsWish(withDaily([done], {})), 'Wish granted! Claim it');
  });
}
