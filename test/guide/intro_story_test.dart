import 'package:dreamloom/ui/guide/intro_story.dart';
import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../world/world_test_utils.dart';

void main() {
  Widget app(Widget child, {bool reduce = true}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        disableAnimations: reduce,
      ),
      child: child,
    ),
  );

  test('captions come from the manifest', () {
    final m = loadManifest();
    expect([for (final f in storyFrames) m[f]!.caption], fallbackStoryCaptions);
  });

  testWidgets('a system bar or keyboard inset change does not restart the '
      'picture drift', (tester) async {
    // QA: didChangeDependencies restarted the Ken Burns drift on any
    // MediaQuery change (edge to edge: bars showing or hiding).
    var pad = EdgeInsets.zero;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return MediaQuery(
              data: MediaQueryData(size: const Size(360, 800), padding: pad),
              child: IntroStory(onDone: () {}),
            );
          },
        ),
      ),
    );
    double scale() => tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.byKey(const Key('story-frame-0')),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .getMaxScaleOnAxis();
    final start = scale();
    await tester.pump(const Duration(milliseconds: 4500));
    final mid = scale();
    expect((mid - start).abs(), greaterThan(0.03));
    set(() => pad = const EdgeInsets.only(top: 24, bottom: 48));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(scale(), closeTo(mid, 0.01), reason: 'the drift jumped back');
  });

  testWidgets('tapping through the four frames ends with one onDone', (
    tester,
  ) async {
    var done = 0;
    final key = GlobalKey<IntroStoryState>();
    await tester.pumpWidget(app(IntroStory(key: key, onDone: () => done++)));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      expect(key.currentState!.frame, i);
      expect(find.text(introLines[i].text), findsOneWidget);
      expect(find.text(fallbackStoryCaptions[i]), findsOneWidget);
      if (i < 3) {
        await tester.tapAt(const Offset(180, 300));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
      }
    }
    expect(done, 0);
    expect(find.byKey(const Key('intro-done')), findsOneWidget);
    await tester.tap(find.byKey(const Key('intro-done')));
    await tester.pump();
    expect(done, 1);
    // Further taps do nothing.
    await tester.tapAt(const Offset(180, 300));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('the first tap finishes the typing, not the frame', (
    tester,
  ) async {
    final key = GlobalKey<IntroStoryState>();
    await tester.pumpWidget(
      app(IntroStory(key: key, onDone: () {}), reduce: false),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(180, 300));
    await tester.pump();
    expect(key.currentState!.frame, 0);
    await tester.tapAt(const Offset(180, 300));
    await tester.pump();
    expect(key.currentState!.frame, 1);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('skip ends it at once and is reachable by screen readers', (
    tester,
  ) async {
    var done = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(IntroStory(onDone: () => done++)));
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Skip story')),
      matchesSemantics(label: 'Skip story', isButton: true, hasTapAction: true),
    );
    await tester.tap(find.byKey(const Key('intro-skip')));
    await tester.pump();
    expect(done, 1);
    await tester.tap(find.byKey(const Key('intro-skip')));
    expect(done, 1);
    handle.dispose();
  });
}
