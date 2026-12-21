import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/town/town_fx.dart';
import 'package:dreamloom/ui/town/town_art.dart';
import 'package:dreamloom/ui/town/town_painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Renders the town at key moments (growth over a run, a workshop going
/// up, a growth spurt, a helper arriving) to docs/town/ for the README and
/// reviews. Files are written only with CAPTURE_SCREENSHOTS=1; without it
/// every frame still renders, which checks the painter end to end.
void main() {
  final write = Platform.environment['CAPTURE_SCREENSHOTS'] == '1';
  const size = Size(360, 300);
  const dpr = 3.0;

  setUpAll(() async {
    await TownArt.bake(6);
  });

  GameState town(List<LoomState> looms, {int global = 0}) {
    var g = quietGame().copyWith(globalUpgrades: global);
    for (var i = 0; i < looms.length; i++) {
      g = g.withLoom(i, looms[i]);
    }
    return g;
  }

  Future<void> frame(
    WidgetTester tester,
    String name,
    GameState g,
    double t, {
    List<TownFx> fx = const [],
    bool boosted = false,
    double tide = 1,
  }) async {
    final clock = ValueNotifier<double>(t);
    final bytes = await tester.runAsync(() async {
      final art = await TownArt.bake(6, town: g.town);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(dpr);
      TownPainter(
        snapshot: TownSnapshot(
          game: g,
          boosted: boosted,
          aurora: false,
          litFraction: 0.2 + 0.1 * g.looms.where((l) => l.owned).length,
          affordableNext: true,
          fx: fx,
          tide: tide,
        ),
        clock: clock,
        art: art,
        dpr: dpr,
      ).paint(canvas, size);
      final image = await recorder.endRecording().toImage(
        (size.width * dpr).round(),
        (size.height * dpr).round(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    clock.dispose();
    expect(bytes, isNotEmpty);
    if (write) {
      Directory('docs/town').createSync(recursive: true);
      File('docs/town/$name.png').writeAsBytesSync(bytes!);
    }
  }

  testWidgets('each town has its own look', (tester) async {
    final looms = [
      for (var i = 0; i < 8; i++)
        LoomState(
          level: 160 - i * 18,
          hasHelper: i < 6,
          upgrades: i < 3 ? 2 : 0,
          running: true,
        ),
    ];
    await frame(
      tester,
      'town_harbour',
      town(looms, global: 1).copyWith(town: 1),
      5,
      tide: 1.7,
    );
    await frame(
      tester,
      'town_isles',
      town(looms, global: 1).copyWith(town: 2),
      5,
    );
  });

  testWidgets('the town over a run', (tester) async {
    await frame(tester, 'grow_1_start', town(const [LoomState(level: 3)]), 2);
    await frame(
      tester,
      'grow_2_first_minutes',
      town(const [
        LoomState(level: 18, hasHelper: true, running: true),
        LoomState(level: 6, running: true, progress: 1),
        LoomState(level: 1),
      ]),
      4,
    );
    await frame(
      tester,
      'grow_3_mid',
      town(const [
        LoomState(level: 160, hasHelper: true, upgrades: 2, running: true),
        LoomState(level: 90, hasHelper: true, upgrades: 1, running: true),
        LoomState(level: 60, hasHelper: true, upgrades: 1, running: true),
        LoomState(level: 30, hasHelper: true, running: true),
        LoomState(level: 8, running: true, progress: 1),
      ], global: 1),
      6,
    );
    await frame(
      tester,
      'grow_4_late',
      town([
        for (var i = 0; i < 8; i++)
          LoomState(
            level: 420 - i * 30,
            hasHelper: true,
            upgrades: 3,
            running: true,
          ),
      ], global: 2),
      8,
      boosted: true,
    );
  });

  testWidgets('a workshop goes up', (tester) async {
    final g = town(const [
      LoomState(level: 12, hasHelper: true, running: true),
      LoomState(level: 1),
    ]);
    const fx = [TownFx(FxKind.build, 1, 0)];
    for (final (i, t) in [(1, 0.35), (2, 0.8), (3, 1.2), (4, 1.55)]) {
      await frame(tester, 'build_$i', g, t, fx: fx);
    }
  });

  testWidgets('level 25: a bigger workshop and a celebration', (tester) async {
    final g = town(const [LoomState(level: 25, running: true)]);
    const fx = [TownFx(FxKind.grow, 0, 0), TownFx(FxKind.milestone, 0, 0)];
    for (final (i, t) in [(1, 0.25), (2, 0.6), (3, 1.0)]) {
      await frame(tester, 'milestone_$i', g, t, fx: fx);
    }
  });

  testWidgets('a helper arrives', (tester) async {
    final g = town(const [
      LoomState(level: 20, hasHelper: true, running: true),
    ]);
    const fx = [TownFx(FxKind.helper, 0, 0)];
    for (final (i, t) in [(1, 0.15), (2, 0.5), (3, 0.9)]) {
      await frame(tester, 'helper_$i', g, t, fx: fx);
    }
  });
}
