import 'dart:async';
import 'dart:typed_data';

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:dreamloom/ui/widgets/town_backdrop.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

void main() {
  testWidgets('loading shows progress; a failure offers Retry', (tester) async {
    var tries = 0;
    await tester.pumpWidget(
      const MaterialApp(home: TownBackdrop(message: 'Loading')),
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: TownBackdrop(message: 'Failed', onRetry: () => tries++),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.tap(find.byKey(const Key('town-retry')));
    expect(tries, 1);
  });

  // QA, 2.0: the button never answered in the game itself. The map's own tap
  // area lay over it, and for a new player Luma's lesson too.
  for (final (who, save) in [
    (
      'a new player',
      GameState.initial(appStart.millisecondsSinceEpoch)
          .copyWith(hintsSeen: {GameController.introHint}),
    ),
    ('a town', quietGame()),
  ]) {
    testWidgets('Retry loads the pictures again: $who', (tester) async {
      var tries = 0;
      final h = AppHarness(
        save: save,
        asIs: true,
        sprites: () => tries++ == 0
            ? throw StateError('no memory')
            : SpriteBank(
                manifest: loadManifest(),
                loader: (asset) => Completer<Uint8List>().future,
              ),
      );
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 30));
      expect(tries, 1);
      final luma = tester.state<LumaGuideState>(find.byType(LumaGuide));
      expect(luma.playing, isEmpty);
      await tester.tap(find.byKey(const Key('town-retry')));
      await h.play(tester, const Duration(seconds: 3));
      expect(tries, 2);
      expect(find.byKey(const Key('town-loading')), findsOneWidget);
      expect(luma.playing, isEmpty);
    });
  }
}
