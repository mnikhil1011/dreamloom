// 1.8, played as a new player: right after hiring Pip ("Works by itself
// now!") the screen dimmed again for "Helpers spin a loom on their own".
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/lessons.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 1, 5, 20);

  GameState game() {
    final g = Engine.skipTutorial(
      GameState.initial(now.millisecondsSinceEpoch),
      now,
    );
    return g.copyWith(
      seenLessons: {for (final l in Lessons.all) l.id}
        ..removeAll(['well_keeper', 'loom_helper', 'postmaster']),
      unlocked: {
        ...g.unlocked,
        'post',
        'well_keeper',
        'loom_helper',
        'postmaster',
        'works',
      },
    );
  }

  List<String> due(GameState g) => [
    for (final l in LessonRules.dueAll(g, now)) l.id,
  ];

  test('nobody is explained once they work here', () {
    var g = game();
    expect(due(g), ['well_keeper', 'loom_helper', 'postmaster']);
    g = g.withStation(StationId.well, g.well.copyWith(keeper: true));
    expect(due(g), ['loom_helper', 'postmaster']);
    g = g.copyWith(
      looms: [g.looms[0].copyWith(hasHelper: true), ...g.looms.skip(1)],
    );
    expect(due(g), ['postmaster']);
    g = g.withStation(StationId.post, g.post.copyWith(keeper: true));
    expect(due(g), isEmpty);
    expect(Engine.lessonDue(g, now), isNull);
    // Ask Luma still has all three to hear.
    expect([
      for (final l in LessonRules.replayable(g, DateTime(2027, 3, 10, 12)))
        l.id,
    ], containsAll(['well_keeper', 'loom_helper', 'postmaster']));
  });
}
