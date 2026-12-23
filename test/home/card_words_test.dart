import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA (1.4 new-player playtest): two lines a new player reads in the
/// first two minutes were wrong.
void main() {
  test('the upgrade lesson points at the badge, not a tap', () {
    // Since 1.4 a tap only does the station's job; the card opens from
    // the arrow badge (or a long press).
    final said = lessons['upgrades']!.lines.map((l) => l.text).join(' ');
    expect(said, isNot(contains('Tap any building')));
    expect(said, contains('arrow badge'));
  });

  test('the slowest-step tips read right for the looms', () {
    expect(
      slowingYouText('The looms', plural: true),
      'The looms are slowing you: upgrade them!',
    );
    expect(
      slowingYouText('The Moon Well'),
      'The Moon Well is slowing you: upgrade it!',
    );
    expect(
      slowestStepText('The looms', plural: true),
      'The looms are the slowest step.',
    );
    expect(
      slowestStepText('The Dream Post'),
      'The Dream Post is the slowest step.',
    );
  });
}
