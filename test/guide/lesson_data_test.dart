import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every lesson has 1-3 short, non-empty lines', () {
    for (final e in lessons.entries) {
      final l = e.value;
      expect(l.id, e.key, reason: 'map key and id agree');
      expect(l.title.trim(), isNotEmpty, reason: l.id);
      expect(l.lines.length, inInclusiveRange(1, 3), reason: l.id);
      for (final line in l.lines) {
        expect(line.text.trim(), isNotEmpty, reason: l.id);
        expect(line.text.length, lessThanOrEqualTo(90), reason: line.text);
        expect(line.text, line.text.trim(), reason: 'no stray spaces');
      }
      if (l.doIt != null) {
        expect(l.doIt!.trim(), isNotEmpty);
        expect(l.doIt!.length, lessThanOrEqualTo(40), reason: l.doIt);
      }
      expect(
        l.target,
        matches(
          RegExp(r'^(none|(station|district|tab|button|moment):[a-z0-9_]+)$'),
        ),
        reason: l.id,
      );
      expect(l.id, matches(RegExp(r'^[a-z][a-z0-9_]*$')));
    }
  });

  test('every system in the 1.3 design has a lesson', () {
    const required = [
      'well',
      'loom',
      'post',
      'keepers',
      'keeper_skills',
      'carriers',
      'lantern_workshop',
      'loomworks',
      'boulevard',
      'market',
      'request_board',
      'library',
      'hill',
      'nightmare_edge',
      'moon_gate',
      'town_level',
      'builders',
      'minigames',
      'nightmare_run',
      'bottle_nightmare',
      'companions',
      'moon_tree',
      'cards',
      'missions',
      'achievements',
      'rare_dreams',
      'events',
      'towns',
      'shop',
      'upgrades',
      'map_moments',
      'falling_star',
      'lost_sleepwalker',
      'jammed_loom',
      'merchant',
      'nightmares',
      'harbour',
      'isles',
      'welcome_back',
      'tonights_wish',
      'mystery_plots',
    ];
    for (final id in required) {
      expect(lessons, contains(id));
    }
  });

  test('the help list order covers every lesson exactly once', () {
    expect(lessonOrder.toSet(), lessons.keys.toSet());
    expect(lessonOrder.length, lessons.length);
  });

  test('the intro has one short line per story frame', () {
    expect(introLines, hasLength(4));
    for (final l in introLines) {
      expect(l.text.trim(), isNotEmpty);
      expect(l.text.length, lessThanOrEqualTo(90), reason: l.text);
    }
  });
}
