import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/ui/town/town_art.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/playthrough.dart';

/// QA playtest: plays a new install through the tutorial to the first Dawn
/// and a return after time away, with the real UI, font and town art, and
/// records the game time of each moment. Screenshots go to
/// `qa-playtest/NN-name.png` only with CAPTURE_PLAYTEST=1.
void main() {
  final write = Platform.environment['CAPTURE_PLAYTEST'] == '1';

  setUpAll(() async {
    for (final (family, asset) in [
      ('Baloo2', 'assets/fonts/Baloo2.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(asset));
      await loader.load();
    }
    await TownArt.bake(6);
  });

  testWidgets('playtest: first launch to first Dawn and back', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    final start = h.clock.now();
    var n = 0;
    final log = <String>[];

    Future<void> shot(String name) async {
      n++;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final mins = h.clock.now().difference(start).inSeconds / 60;
      final line =
          '${n.toString().padLeft(2, '0')}-$name at ${mins.toStringAsFixed(1)} min: '
          'dreamlight ${h.game.dreamlight.toStringAsFixed(0)}, '
          'looms ${h.game.looms.where((l) => l.owned).length}, '
          'helpers ${h.game.looms.where((l) => l.hasHelper).length}';
      log.add(line);
      if (!write) return;
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('screen')),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      Directory('qa-playtest').createSync();
      File('qa-playtest/${n.toString().padLeft(2, '0')}-$name.png')
          .writeAsBytesSync(bytes!);
    }

    await shot('first-launch');
    await runPlaythrough(
      tester,
      h,
      checkpoint: (name) async {
        await shot(name);
        if (name == 'looms') {
          for (final tab in ['Upgrades', 'Helpers', 'Shop', 'Dawn']) {
            await h.openTab(tester, tab);
            await shot('tab-$tab');
          }
          await h.openTab(tester, 'Town');
        }
      },
    );
    await shot('after-dawn');
    // Play the second night a little, then leave for 3 hours.
    await h.play(tester, const Duration(minutes: 5));
    await shot('night2-5min');
    await h.c.onPause();
    h.clock.advance(const Duration(hours: 3));
    h.c.onResume();
    await h.settle(tester, frames: 6);
    await shot('back-after-3h');
    File('qa-playtest-log.txt').writeAsStringSync('${log.join('\n')}\n');
    // ignore: avoid_print
    print(log.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
