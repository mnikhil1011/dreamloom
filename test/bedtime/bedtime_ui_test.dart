import 'dart:io';

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/bedtime.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/ui/bedtime/bedtime_sheet.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/bedtime_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/device_services.dart';
import 'package:dreamloom/services/home_widget_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart' show capture, captureScreens, loadFonts;

Future<GameController> _controller(
  FakeShare share,
  FakeHomeWidget widget, [
  GameState? save,
]) async {
  final now = DateTime(2027, 3, 10, 12);
  final container = ProviderContainer(
    overrides: [
      servicesProvider.overrideWithValue(
        Services.fake(
          clock: FakeClock(now),
          save: MemorySaveService(
            encodeSave(
              save ?? withTown(gameWithLooms(level: 10, helpers: true)),
            ),
          ),
          share: share,
          homeWidget: widget,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  final c = container.read(gameProvider.notifier);
  await c.start();
  return c;
}

/// The bedtime dream, its postcard, and the jar on the home screen.
void main() {
  setUpAll(loadFonts);
  final evening = DateTime(2027, 6, 11, 20);
  final morning = DateTime(2027, 6, 12, 8);
  Finder key(String k) => find.byKey(Key(k));

  Future<AppHarness> town(
    WidgetTester tester, {
    required DateTime now,
    BedtimeState bedtime = const BedtimeState(),
    double width = 411,
    double height = 860,
    double textScale = 1,
  }) async {
    final g = quietGame(now: now);
    final h = AppHarness(
      save: g.copyWith(
        dreamlight: 1e9,
        bedtime: bedtime,
        growth: g.growth.copyWith(town: 14.0),
      ),
      now: now,
    );
    await h.pump(tester, width: width, height: height, textScale: textScale);
    await h.play(tester, const Duration(milliseconds: 300));
    return h;
  }

  BedtimeState last(DateTime now) =>
      BedtimeState(dream: BuildGroup.weave, picked: localDayIndex(now) - 1);

  Future<void> shot(WidgetTester tester, String name) async {
    if (!captureScreens) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    await tester.pump();
    await capture(
      tester,
      const Key('screen'),
      name,
      dir: 'docs/screens19',
      pixelRatio: 1.5,
    );
  }

  testWidgets('the evening: one tap tucks the town in', (tester) async {
    final h = await town(tester, now: evening);
    expect(key('bed-button'), findsOneWidget);
    await tester.tap(key('bed-button'));
    await h.settle(tester, frames: 16);
    expect(key('bed-ask'), findsOneWidget);
    await shot(tester, 'bed_evening');
    final d = BedtimeRules.offered(h.game, h.c.now).first;
    await h.tap(tester, 'bed-pick-${d.name}');
    expect(h.game.bedtime.dream, d);
    expect(key('bed-tucked'), findsOneWidget);
  });

  testWidgets('at noon nothing calls from the town', (tester) async {
    await town(tester, now: DateTime(2027, 6, 11, 12));
    expect(key('bed-button'), findsNothing);
  });

  testWidgets('the morning: one tap opens it, then the postcard', (
    tester,
  ) async {
    final h = await town(tester, now: morning, bedtime: last(morning));
    await tester.tap(key('bed-button'));
    await h.settle(tester, frames: 16);
    await shot(tester, 'bed_morning');
    await h.tap(tester, 'bed-open');
    await h.settle(tester, frames: 16);
    expect(key('bed-postcard'), findsOneWidget);
    expect(key('bed-found'), findsOneWidget);
    expect(h.game.bedtime.cards, hasLength(1));
    await shot(tester, 'bed_postcard');
    await tester.ensureVisible(key('bed-done'));
    await h.tap(tester, 'bed-done');
    // Kept in the album; a tap shows it again.
    expect(key('bed-postcard'), findsNothing);
    await tester.ensureVisible(key('bed-card-0'));
    await h.tap(tester, 'bed-card-0');
    expect(key('bed-postcard'), findsOneWidget);
    expect(key('bed-found'), findsNothing);
  });

  for (final (w, he, ts) in const [(320.0, 570.0, 2.0), (360.0, 640.0, 1.3)]) {
    testWidgets('fits $w x $he with text $ts', (tester) async {
      final h = await town(
        tester,
        now: morning,
        bedtime: last(morning),
        width: w,
        height: he,
        textScale: ts,
      );
      // The list builds only what is near the screen.
      Future<void> show(String k, {double by = 80}) async {
        await tester.scrollUntilVisible(
          key(k),
          by,
          scrollable: find
              .descendant(
                of: key('bed-sheet'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await h.settle(tester, frames: 4);
      }

      await tester.tap(key('bed-button'));
      await h.settle(tester, frames: 16);
      await show('bed-open');
      await h.tap(tester, 'bed-open');
      await h.settle(tester, frames: 16);
      expect(tester.takeException(), isNull);
      await show('bed-done');
      await h.tap(tester, 'bed-done');
      await h.settle(tester, frames: 16);
      await show('bed-ask', by: -80);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('small phone, big text: whole words, and an old postcard is '
      'seen when tapped', (tester) async {
    final h = await town(
      tester,
      now: evening,
      width: 320,
      height: 570,
      textScale: 2,
      bedtime: BedtimeState(
        cards: [
          for (var d = 0; d < 3; d++)
            Postcard(day: d, dream: BuildGroup.weave, town: 8),
        ],
      ),
    );
    await tester.tap(key('bed-button'));
    await h.settle(tester, frames: 16);
    for (final d in BedtimeRules.offered(h.game, h.c.now)) {
      final word = find.descendant(
        of: key('bed-pick-${d.name}'),
        matching: find.text(d.label),
      );
      final lines = tester.renderObject<RenderParagraph>(
        find.descendant(of: word, matching: find.byType(RichText)),
      );
      expect(
        lines.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: d.label.length),
        ),
        hasLength(1),
        reason: '${d.label} is broken in two',
      );
    }
    await tester.drag(key('bed-sheet'), const Offset(0, -900));
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'bed-card-1');
    final sheet = tester.getRect(key('bed-sheet'));
    final card = tester.getRect(key('bed-postcard'));
    expect(card.top, greaterThanOrEqualTo(sheet.top - 1));
  });

  test('every kind of dream has its picture and its words', () {
    for (final g in BuildGroup.values) {
      expect(File(IslandPic.asset(dreamPicture(g))).existsSync(), isTrue);
      expect(Bedtime.dreams[g]!.$1, isNotEmpty);
    }
  });

  test('sharing sends the picture and the store link', () async {
    final share = FakeShare();
    final widget = FakeHomeWidget();
    final c = await _controller(share, widget);
    await c.sharePostcard(Uint8List.fromList([1, 2, 3]));
    expect(share.pictures.single, [1, 2, 3]);
    expect(share.shared.single, contains('play.google.com'));
  });

  test('the jar fills only when somebody works on, for eight hours', () async {
    final widget = FakeHomeWidget();
    final c = await _controller(FakeShare(), widget);
    await c.onPause();
    final look = widget.look!;
    expect(look.full!.difference(look.start!), const Duration(hours: 8));
    expect(look.ready, isNotEmpty);
    c.onResume();
    expect(widget.look!.full, isNull);

    final alone = FakeHomeWidget();
    final fresh = await _controller(FakeShare(), alone, GameState.initial(0));
    await fresh.onPause();
    expect(alone.look!.full, isNull);
  });

  testWidgets('a phone that refuses the widget only misses it', (tester) async {
    const channel = MethodChannel('com.dreamloom.idle/widget');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'no'),
    );
    const w = AndroidHomeWidget(channel);
    await w.show(const JarLook(filling: 'a', ready: 'b', empty: 'c'));
    expect(await w.canPin(), isFalse);
    await w.pin();
  });

  test('home screens can show every view of the widget', () {
    // RemoteViews takes only these; one other breaks the whole widget.
    const allowed = {'LinearLayout', 'FrameLayout', 'ImageView', 'TextView'};
    const res = 'android/app/src/main/res';
    final xml = File('$res/layout/widget_jar.xml').readAsStringSync();
    final views = RegExp('<([A-Z][A-Za-z.]*)')
        .allMatches(xml)
        .map((m) => m.group(1)!)
        .toSet();
    expect(allowed.containsAll(views), isTrue, reason: '$views');
    for (final m in RegExp('@drawable/([a-z_]+)').allMatches(
      xml +
          File('$res/xml/widget_jar_info.xml').readAsStringSync() +
          File('$res/drawable/widget_jar_fill.xml').readAsStringSync(),
    )) {
      final n = m.group(1)!;
      expect(
        File('$res/drawable/$n.xml').existsSync() ||
            File('$res/drawable-nodpi/$n.webp').existsSync(),
        isTrue,
        reason: n,
      );
    }
  });
}
