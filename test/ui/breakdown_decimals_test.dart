import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/breakdown.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 UX review): "where this number comes from" cut small numbers to
/// whole ones. A new Moon Well makes 1.5 moonlight a second but read "1",
/// so for a new player the lines did not multiply up to the total.
void main() {
  test('small numbers keep their decimals', () {
    final g = Engine.skipTutorial(
      GameState.initial(appStart.millisecondsSinceEpoch),
      appStart,
    );
    final b = Breakdown.station(g, const StationRef(StationId.well), appStart)!;
    expect(b.total, 1.5);
    expect(b.factors.first.text, '1.5');
    expect(b.totalText, '1.5');
  });

  test('whole and big numbers read as before', () {
    expect(const Factor('a', 1, start: true).text, '1');
    expect(const Factor('a', 250.4, start: true).text, '250');
    expect(const Factor('a', 12300, start: true).text, '12.3K');
    expect(const Factor('a', 2).text, 'x2');
  });
}
