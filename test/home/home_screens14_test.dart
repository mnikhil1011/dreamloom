// The 1.4 shots (docs/screens14/ with CAPTURE_SCREENSHOTS=1, 1080x2400:
// 360x800 dp at 3x): the first minute, a spin with its ring and a ready
// bubble, the card at peek, the flow strip, a tier-up, the chips with
// their close buttons and the goals button, the currency explainer and
// the Moon Well's five looks. Without the variable the same scenes still
// run as checks.
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:dreamloom/ui/world/world_scene.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

const _screen = Key('screen');

Future<AppHarness> _open(WidgetTester tester, GameState save) async {
  save = Engine.claimChest(save, appStart).copyWith(stars: save.stars);
  await tester.runAsync(loadFonts);
  final bank = testBank(decodeScale: 0.5);
  await preloadTown(tester, bank, save);
  final h = AppHarness(save: save, asIs: true, sprites: () => bank);
  await h.pump(tester, width: 360, height: 800);
  await settleReal(tester, ms: 400);
  await h.settle(tester, frames: 20);
  return h;
}

WorldHomeState _world(WidgetTester tester) =>
    tester.state<WorldHomeState>(find.byType(WorldHome));

void main() {
  testWidgets('first minute: Luma at the well', (tester) async {
    final g = GameState.initial(appStart.millisecondsSinceEpoch).copyWith(
      hintsSeen: {'intro'},
      lastSeenMs: appStart.millisecondsSinceEpoch,
    );
    final h = await _open(tester, g);
    // The first draw, then the loom step.
    h.c.tapWell();
    await h.play(tester, const Duration(seconds: 3));
    await h.settle(tester, frames: 10);
    expect(h.game.well.stock, greaterThan(0));
    await capture(tester, _screen, 'first_minute');
  });

  testWidgets('mid-spin: a ring round the loom, a ready bubble', (
    tester,
  ) async {
    final base = Engine.skipTutorial(
      GameState.initial(appStart.millisecondsSinceEpoch),
      appStart,
    );
    final g = base
        .withStation(StationId.well, base.well.copyWith(stock: 20, level: 3))
        .copyWith(
          looms: [
            const LoomState(level: 3, running: true, progress: 0.9),
            const LoomState(level: 1),
            for (var i = 2; i < 8; i++) const LoomState(),
          ],
          seenLessons: {for (final l in Lessons.all) l.id},
          hintsSeen: {'intro', for (final r in Resource.values) r.hint},
          totalEarned: 200,
          unlocked: {...base.unlocked, 'post'},
        );
    final h = await _open(tester, g);
    await h.settle(tester, frames: 4);
    final w = _world(tester);
    // The idle loom has moonlight to spin: its bubble is up.
    expect(w.town.scene.byId('loom_1')!.fx!.ready, ReadyKind.ready);
    expect(w.town.scene.byId('loom_0')!.fx!.working, isTrue);
    await capture(tester, _screen, 'mid_spin_ring_ready');
  });

  testWidgets('the card at peek size', (tester) async {
    final g = playedFor(const Duration(minutes: 6));
    final h = await _open(tester, g);
    final w = _world(tester);
    // Remembered size first: the card then opens at peek, and the camera
    // only moves if the strip would cover the well.
    w.widget.home.setPanelSize(PanelSize.peek);
    w.openCard('well');
    await h.settle(tester, frames: 20);
    final panel = tester.getRect(find.byKey(const Key('station-panel')));
    // At most 15% of a 1080x2400 screen (800 dp tall).
    expect(panel.height, lessThanOrEqualTo(800 * 0.15));
    await capture(tester, _screen, 'card_peek');
    w.widget.home.setPanelSize(PanelSize.full);
  });

  testWidgets('the flow strip', (tester) async {
    final g = playedFor(const Duration(minutes: 4));
    final h = await _open(tester, g);
    expect(find.byKey(const Key('flow-strip')), findsOneWidget);
    await h.settle(tester);
    await capture(tester, _screen, 'flow_strip');
  });

  testWidgets('a tier-up', (tester) async {
    final g = playedFor(const Duration(minutes: 6));
    final h = await _open(tester, g);
    final w = _world(tester);
    w.tierUp('well', StationId.well, 2);
    await h.settle(tester, frames: 8);
    expect(find.textContaining('Stone Well, x2 moonlight'), findsOneWidget);
    await capture(tester, _screen, 'tier_up');
  });

  testWidgets('chips with a close button, and the goals button', (
    tester,
  ) async {
    final g = playedFor(const Duration(minutes: 12));
    final h = await _open(tester, g);
    final closes = find.byKey(const Key('chip-close'));
    expect(closes, findsWidgets);
    // Close the last chip: it folds into the goals button.
    await tester.tap(closes.last);
    await h.settle(tester);
    expect(find.byKey(const Key('goals-button')), findsOneWidget);
    await capture(tester, _screen, 'chips_close_goals');
  });

  testWidgets('the currency explainer', (tester) async {
    final g = playedFor(const Duration(minutes: 6));
    final h = await _open(tester, g);
    await tester.tap(find.byKey(const Key('flow-strip')));
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('flow-explainer')), findsOneWidget);
    await capture(tester, _screen, 'currency_explainer');
  });

  testWidgets('the Moon Well, all five looks', (tester) async {
    await tester.runAsync(loadFonts);
    final bank = testBank(decodeScale: 0.5);
    final names = [for (var t = 1; t <= 5; t++) 'moon_well_t$t'];
    await tester.runAsync(() => bank.ensure(names));
    for (final n in names) {
      expect(bank.frame(n), isNotNull, reason: n);
    }
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: _screen,
          child: ColoredBox(
            color: const Color(0xFF1B1842),
            child: CustomPaint(
              size: const Size(360, 800),
              painter: _TierRow(bank, names),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await capture(tester, _screen, 'moon_well_tiers');
    bank.dispose();
  });
}

/// The five looks, true to scale on two ground lines, with their names
/// and the level each arrives at.
class _TierRow extends CustomPainter {
  _TierRow(this.bank, this.names);

  final SpriteBank bank;
  final List<String> names;

  static TextPainter _text(String t, double size, Color color, double w) =>
      TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Baloo2',
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w);

  @override
  void paint(Canvas canvas, Size size) {
    final title = _text(
      'The Moon Well, Lv 1 to 100',
      24,
      const Color(0xFFFFE7A3),
      size.width,
    );
    title.paint(canvas, Offset((size.width - title.width) / 2, 40));
    // One pixels-per-unit for all, so the growth shows as it is.
    const scale = 165 / 985;
    final rows = [
      (ground: 380.0, slots: [0, 1, 2]),
      (ground: 680.0, slots: [3, 4]),
    ];
    for (final row in rows) {
      final slot = size.width / row.slots.length;
      for (final (k, i) in row.slots.indexed) {
        final f = bank.frame(names[i]);
        if (f == null) continue;
        final cx = slot * (k + 0.5);
        var r = f.screenRect(Offset(cx, row.ground), scale);
        r = r.shift(Offset(cx - r.center.dx, 0));
        canvas.drawImageRect(
          f.color.page,
          f.color.rect,
          r,
          Paint()..filterQuality = FilterQuality.medium,
        );
        final label = _text(
          '${Tiers.name(StationId.well, i + 1)}\nLv ${Tiers.levels[i]}',
          14,
          const Color(0xFFFFE7A3),
          slot - 8,
        );
        label.paint(canvas, Offset(cx - label.width / 2, r.bottom + 2));
      }
    }
  }

  @override
  bool shouldRepaint(_TierRow old) => false;
}
