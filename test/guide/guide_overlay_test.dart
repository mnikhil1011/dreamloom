import 'dart:ui' as ui;

import 'package:dreamloom/ui/guide/guide_overlay.dart';
import 'package:dreamloom/ui/guide/lesson_player.dart';
import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(Widget child, {bool reduce = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 800),
        disableAnimations: reduce,
      ),
      child: child,
    ),
  );

  final targetKey = GlobalKey();
  var pressed = 0;

  Widget screen() => Scaffold(
    body: Stack(
      children: [
        Positioned(
          left: 100,
          top: 500,
          width: 120,
          height: 60,
          child: ElevatedButton(
            key: targetKey,
            onPressed: () => pressed++,
            child: const Text('Well'),
          ),
        ),
      ],
    ),
  );

  setUp(() => pressed = 0);

  /// Taps through typing until the hint shows (typing is finished).
  Future<void> finishTyping(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('finds a widget target and cuts it out of the dim layer', (
    tester,
  ) async {
    final key = GlobalKey<GuideOverlayState>();
    await tester.pumpWidget(
      app(
        GuideOverlay(
          key: key,
          step: GuideStep(
            targetResolver: GuideTargets.widget(targetKey),
            lines: const [LumaLine('Tap the well!')],
          ),
          child: screen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final target = key.currentState!.target!;
    expect(target, const Rect.fromLTWH(100, 500, 120, 60));
    expect(find.byKey(const Key('guide-finger')), findsOneWidget);
    expect(find.text('Tap the well!'), findsOneWidget);

    // The painted cut-out: clear inside the hole, dim outside.
    final hole = target.inflate(8);
    final rec = ui.PictureRecorder();
    GuideDimPainter(
      hole: hole,
      pulse: 0.5,
    ).paint(Canvas(rec), const Size(400, 800));
    final img = await tester.runAsync(
      () => rec.endRecording().toImage(400, 800),
    );
    final bytes = (await tester.runAsync(
      () => img!.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    int alphaAt(Offset p) =>
        bytes.getUint8((p.dy.toInt() * 400 + p.dx.toInt()) * 4 + 3);
    expect(alphaAt(hole.center), 0);
    expect(alphaAt(const Offset(20, 20)), greaterThan(150));
    expect(alphaAt(const Offset(390, 790)), greaterThan(150));
  });

  testWidgets('a tap through the cut-out reaches the game and ends the step', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      app(
        GuideOverlay(
          step: GuideStep(
            targetResolver: GuideTargets.widget(targetKey),
            lines: const [LumaLine('Tap the well!')],
            doIt: 'Tap it!',
          ),
          onStepDone: () => done++,
          child: screen(),
        ),
      ),
    );
    await finishTyping(tester);
    // A tap outside does not end a step that waits for the target.
    await tester.tapAt(const Offset(30, 100));
    await tester.pump();
    expect(done, 0);
    expect(find.text('Tap it!'), findsOneWidget);
    await tester.tapAt(const Offset(160, 530));
    await tester.pump();
    expect(pressed, 1, reason: 'the button underneath got the tap');
    expect(done, 1);
  });

  testWidgets('without tap-through the target is shown but blocked', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      app(
        GuideOverlay(
          step: GuideStep(
            targetResolver: GuideTargets.widget(targetKey),
            lines: const [LumaLine('Look, the well.')],
            allowTapThrough: false,
          ),
          onStepDone: () => done++,
          child: screen(),
        ),
      ),
    );
    await finishTyping(tester);
    await tester.tapAt(const Offset(160, 530));
    await tester.pump();
    expect(pressed, 0);
    expect(done, 1);
  });

  testWidgets('taps go through lines, then finish; skip is a real button', (
    tester,
  ) async {
    var done = 0, skipped = 0;
    await tester.pumpWidget(
      app(
        GuideOverlay(
          step: GuideStep.say(const ['One.', 'Two.', 'Three.']),
          onStepDone: () => done++,
          onSkip: () => skipped++,
          child: screen(),
        ),
        reduce: true,
      ),
    );
    await tester.pump();
    expect(find.text('One.'), findsOneWidget);
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    await tester.pump();
    expect(find.text('Two.'), findsOneWidget);
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    await tester.pump();
    expect(find.text('Three.'), findsOneWidget);
    expect(done, 0);
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(done, 1);

    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Skip tutorial'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Skip tutorial')),
      matchesSemantics(
        label: 'Skip tutorial',
        isButton: true,
        hasTapAction: true,
      ),
    );
    // Luma's line is read out in full.
    expect(find.bySemanticsLabel(RegExp('Three')), findsWidgets);
    handle.dispose();
    await tester.tap(find.byKey(const Key('guide-skip')));
    expect(skipped, 1);
  });

  testWidgets('typing finishes early on a tap', (tester) async {
    final key = GlobalKey<GuideOverlayState>();
    var done = 0;
    await tester.pumpWidget(
      app(
        GuideOverlay(
          key: key,
          step: GuideStep.say(const [
            'A rather long line that takes a while to type out, letter by letter.',
          ]),
          onStepDone: () => done++,
          child: screen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(done, 0, reason: 'the first tap only finishes the typing');
    await tester.pump();
    expect(find.text('Tap to finish'), findsOneWidget);
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('a world target follows the camera', (tester) async {
    final worldKey = GlobalKey();
    final cam = WorldCamera()..viewport = const Size(400, 800);
    final key = GlobalKey<GuideOverlayState>();
    await tester.pumpWidget(
      app(
        GuideOverlay(
          key: key,
          step: GuideStep(
            targetResolver: GuideTargets.world(
              worldKey: worldKey,
              camera: cam,
              point: const WorldPoint(1, 1),
              lift: 0,
              radius: 40,
            ),
            lines: const [LumaLine('That one.')],
          ),
          child: SizedBox.expand(key: worldKey),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final before = key.currentState!.target!;
    expect(before.center, cam.toScreen(const WorldPoint(1, 1)));
    expect(before.width, 80);
    cam.panBy(const Offset(-50, 20));
    cam.zoomTo(1.5);
    await tester.pump(const Duration(milliseconds: 16));
    final after = key.currentState!.target!;
    expect(after.center, cam.toScreen(const WorldPoint(1, 1)));
    expect(after.width, closeTo(120, 1e-9));
  });

  testWidgets('LessonPlayer runs steps in order and reports the end', (
    tester,
  ) async {
    final player = GlobalKey<LessonPlayerState>();
    final results = <bool>[];
    final started = <int>[];
    await tester.pumpWidget(
      app(
        LessonPlayer(
          key: player,
          steps: [
            ...lessonSteps(lessons['well']!, GuideTargets.widget(targetKey)),
            GuideStep.say(const ['Lovely. Now the loom.']),
          ],
          onFinished: results.add,
          onStep: started.add,
          child: screen(),
        ),
        reduce: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(started, [0]);
    // The well lesson waits for the well: tap it through the cut-out.
    await tester.tapAt(const Offset(160, 530));
    await tester.pump();
    expect(pressed, 1);
    expect(player.currentState!.index, 1);
    expect(started, [0, 1]);
    await tester.pump();
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();
    expect(results, [false]);
    expect(find.byKey(const Key('guide-skip')), findsNothing);
  });

  testWidgets('LessonPlayer skip ends the lesson once', (tester) async {
    final results = <bool>[];
    await tester.pumpWidget(
      app(
        LessonPlayer(
          steps: lessonSteps(lessons['keepers']!, GuideTargets.none),
          onFinished: results.add,
          child: screen(),
        ),
        reduce: true,
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('guide-skip')));
    await tester.pump();
    expect(results, [true]);
  });
}
