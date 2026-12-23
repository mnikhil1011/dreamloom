import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/screens/home_screen.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/widgets/murmur_ticker.dart';
import 'package:dreamloom/ui/widgets/top_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The game ticks 10 times a second. The numbers that change should
/// rebuild; the home screen, the tabs' lists and the news line should
/// not.
void main() {
  testWidgets('ten seconds of ticks rebuild only what changed', (tester) async {
    // Districts already open (1.4's earlier unlocks would otherwise open
    // two mid-test, each a legitimate rebuild for its banner).
    final g = quietGame(dreamlight: 1e6).copyWith(
      totalEarned: 1e10,
      looms: [
        for (var i = 0; i < 8; i++) const LoomState(level: 40, hasHelper: true),
      ],
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    final counts = <Type, int>{};
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final t = element.widget.runtimeType;
      counts[t] = (counts[t] ?? 0) + 1;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (var i = 0; i < 100; i++) {
      h.clock.advance(const Duration(milliseconds: 100));
      h.c.advance();
      await tester.pump(const Duration(milliseconds: 100));
    }
    debugOnRebuildDirtyWidget = null;
    expect(h.game.dreamlight, greaterThan(1e6));
    // The counter works: the top bar shows the dreamlight every tick.
    expect(counts[TopBar] ?? 0, greaterThan(50), reason: '$counts');
    // 100 ticks, a frame each: the screen itself rebuilds rarely.
    expect(counts[HomeScreen] ?? 0, lessThan(5), reason: '$counts');
    expect(counts[WorldHome] ?? 0, lessThan(5), reason: '$counts');
    expect(counts[MurmurTicker] ?? 0, lessThan(5), reason: '$counts');
  });
}
