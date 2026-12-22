import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// QA (device run, API 26): Luma hovers by the Moon Well, inside the
/// tutorial's circle round the well. A tap on the middle of the circle
/// hit her and opened Ask Luma instead of drawing moonlight, and Luma
/// then asked for the well again, round and round. While the tutorial
/// runs she must not take taps, so they reach the well under her.
void main() {
  test('Luma takes no taps during the tutorial, and does after it', () {
    final g = GameState.initial(ms(t0));
    expect(g.tutorialStep, lessThan(GameState.tutorialDone));
    final town = TownScene()..sync(g, t0);
    expect(town.scene.byId('luma')!.tappable, isFalse);

    town.sync(g.copyWith(tutorialStep: GameState.tutorialDone), t0);
    expect(town.scene.byId('luma')!.tappable, isTrue);
  });
}
