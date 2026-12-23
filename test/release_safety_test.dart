import 'dart:io';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/test_tools.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

/// What must never reach the Play Store build.
void main() {
  test('only the test APK has the skip-ahead menu', () {
    final flows = Directory('.github/workflows').listSync().whereType<File>();
    for (final f in flows) {
      final builds = f
          .readAsLinesSync()
          .where((l) => l.contains('flutter build') && l.contains('TEST_TOOLS'))
          .isNotEmpty;
      expect(builds, f.path.endsWith('test-apk.yml'), reason: f.path);
    }
    expect(
      File('config/release.env.example').readAsStringSync(),
      isNot(contains('TEST_TOOLS')),
    );
    // Off unless a build asks for it.
    expect(TestTools.enabled, isFalse);
  });

  testWidgets('holding the version does nothing in the store build', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester, frames: 20);
    await h.scrollTo(tester, find.byKey(const Key('version')));
    await tester.longPress(find.byKey(const Key('version')));
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('tester-sheet')), findsNothing);
    await h.c.skipDays(5);
    expect(h.game.testSkipDays, 0);
  }, skip: TestTools.enabled);

  test('no half-built island shows', () {
    expect(Islands.previewUnbuilt, isFalse);
  });
}
