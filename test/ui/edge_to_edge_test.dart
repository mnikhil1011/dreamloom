import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/cloud_save.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Edge to edge (Android 15+ with targetSdk 35 and up): the app draws
/// under the status bar, the navigation bar and, in landscape, a side
/// navigation bar or a camera cutout. Nothing that can be read or tapped
/// may sit under them.
void main() {
  GameState veteran() => quietGame(dreamlight: 4e12).copyWith(
    stars: 300,
    shards: 500,
    dawnCount: 5,
    looms: [
      for (var i = 0; i < 8; i++) const LoomState(level: 60, hasHelper: true),
    ],
  );

  /// Insets in logical pixels: (left, top, right, bottom).
  const cases = <(String, Size, EdgeInsets)>[
    ('3-button nav', Size(412, 915), EdgeInsets.fromLTRB(0, 48, 0, 48)),
    ('gesture nav', Size(412, 915), EdgeInsets.fromLTRB(0, 48, 0, 24)),
    ('landscape side nav', Size(915, 412), EdgeInsets.fromLTRB(48, 24, 48, 0)),
    ('tablet', Size(1280, 800), EdgeInsets.fromLTRB(0, 32, 0, 24)),
  ];

  for (final (name, size, inset) in cases) {
    Future<AppHarness> pump(WidgetTester tester, {CloudSave? cloud}) async {
      final h = AppHarness(
        save: veteran(),
        cloud: cloud ?? const NoCloudSave(),
      );
      final pad = FakeViewPadding(
        left: inset.left * 3,
        top: inset.top * 3,
        right: inset.right * 3,
        bottom: inset.bottom * 3,
      );
      tester.view.padding = pad;
      tester.view.viewPadding = pad;
      await h.pump(tester, width: size.width, height: size.height);
      return h;
    }

    final safe = Rect.fromLTRB(
      inset.left,
      inset.top,
      size.width - inset.right,
      size.height - inset.bottom,
    );

    void inside(WidgetTester tester, Finder f, String what) {
      final r = tester.getRect(f.first);
      expect(
        safe.inflate(0.5).contains(r.topLeft) &&
            safe.inflate(0.5).contains(r.bottomRight),
        isTrue,
        reason: '$what at $r is outside the safe area $safe',
      );
    }

    testWidgets('home: top bar, tabs and nav bar clear the bars, $name', (
      tester,
    ) async {
      final h = await pump(tester);
      for (final tip in ['Journal', 'Friends', 'Settings']) {
        inside(tester, find.byTooltip(tip), tip);
      }
      inside(tester, find.byKey(const Key('dreamlight')), 'dreamlight');
      // The icons (labels wrap in the square test font, not in Baloo 2).
      for (final icon in [
        Icons.nights_stay_rounded,
        Icons.auto_awesome_rounded,
        Icons.bedtime_rounded,
        Icons.wb_twilight_rounded,
        Icons.storefront_rounded,
      ]) {
        inside(
          tester,
          find.descendant(
            of: find.byKey(const Key('nav')),
            matching: find.byIcon(icon),
          ),
          'nav $icon',
        );
      }
      // A station card ends above the nav bar, scrolled to its end.
      h.world.widget.home.select(StationRef.fromSprite('loom_0'));
      await h.settle(tester);
      await tester.drag(
        find.byKey(const Key('station-panel-scroll')).last,
        const Offset(0, -5000),
      );
      await h.settle(tester);
      inside(tester, find.byKey(const Key('station-panel')), 'station card');
    });

    testWidgets('sheets end above the nav bar, $name', (tester) async {
      final h = await pump(tester, cloud: FakeCloudSave());
      await tester.tap(find.byTooltip('Settings'));
      await h.settle(tester);
      await tester.drag(AppHarness.pageList.last, const Offset(0, -3000));
      await h.settle(tester, frames: 2);
      inside(tester, find.textContaining('Dreamloom '), 'version line');
      inside(tester, find.byTooltip('Close').last, 'close');
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
      await tester.tap(find.byTooltip('Journal'));
      await h.settle(tester);
      await h.tap(tester, 'journal-achievements');
      inside(tester, find.byTooltip('Close').last, 'achievements close');
    });

    testWidgets('Moon Tree: the trunk and tier 1 clear the bars, $name', (
      tester,
    ) async {
      final h = await pump(tester);
      await tester.tap(find.byTooltip('Journal'));
      await h.settle(tester);
      await h.tap(tester, 'journal-tree');
      // The tree opens at its foot.
      inside(tester, find.byKey(const Key('node-inc_warm')), 'tier 1 node');
      inside(tester, find.byTooltip('Back'), 'back');
      await tester.drag(
        find.byKey(const Key('tree-scroll')),
        const Offset(0, 5000),
      );
      await h.settle(tester, frames: 2);
      inside(tester, find.byKey(const Key('tree-summary')), 'summary');
    });

    testWidgets('event screen: last goal clears the bars, $name', (
      tester,
    ) async {
      final h = await pump(tester);
      h.c.setEventPreview(true);
      await h.settle(tester);
      await h.tap(tester, 'event-chip');
      final last = find.byKey(const Key('event-goal-6'));
      await h.scrollTo(tester, last);
      await tester.drag(
        find.byKey(const Key('event-list')),
        const Offset(0, -3000),
      );
      await h.settle(tester, frames: 2);
      inside(tester, last, 'last goal');
      await tester.drag(
        find.byKey(const Key('event-list')),
        const Offset(0, 8000),
      );
      await h.settle(tester, frames: 2);
      inside(tester, find.byKey(const Key('event-loom-0')), 'first loom');
    });

    testWidgets('pop-ups clear the bars, $name', (tester) async {
      final h = await pump(tester);
      h.clock.advance(const Duration(hours: 5));
      h.c.onResume();
      await h.settle(tester);
      inside(tester, find.byKey(const Key('collect-x2')), 'collect x2');
      inside(tester, find.byKey(const Key('collect')), 'collect');
    });
  }
}
