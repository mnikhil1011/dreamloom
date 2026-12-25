import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/lessons.dart';
import 'package:dreamloom/ui/guide/lesson_player.dart';
import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/simulator.dart';
import '../helpers/fixtures.dart';

void main() {
  final now = DateTime(2027, 3, 10, 12);

  test('Luma introduces places only, and never what shows itself', () {
    final all = {for (final l in Lessons.all) l.id};
    expect(all.containsAll(LessonRules.shownAnyway), isTrue);
    expect(all.length - LessonRules.shownAnyway.length, lessThanOrEqualTo(14));
    // A whole first night: what comes up is never one of those.
    var g = gameWithLooms(level: 30, helpers: true).copyWith(dawnCount: 1);
    g = Simulator().story(g, now);
    final told = <String>[];
    for (var i = 0; i < 40; i++) {
      final due = LessonRules.due(g, now);
      if (due == null) break;
      told.add(due.id);
      g = LessonRules.markSeen(g, due.id);
    }
    expect(LessonRules.due(g, now), isNull);
    expect(told.toSet().intersection(LessonRules.shownAnyway), isEmpty);
  });

  test('what she does not tell can still be read', () {
    final g = gameWithLooms(
      level: 30,
      helpers: true,
    ).copyWith(stars: 5, dreamlight: 1e12);
    final ids = {for (final l in LessonRules.replayable(g, now)) l.id};
    expect(ids, contains('shop'));
    expect(ids, contains('upgrades'));
  });

  test('she says one sentence; asked, she tells it all', () {
    for (final l in lessons.values) {
      final short = lessonSteps(l, (_) => null, short: true);
      expect(short.single.lines.length, 1, reason: l.id);
      expect(lessonSteps(l, (_) => null).single.lines, l.lines);
    }
  });
}
