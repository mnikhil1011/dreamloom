import 'package:dreamloom/services/cloud_save.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dreamloom/ui/widgets/cloud_save_tile.dart';

import '../helpers/app_harness.dart';

/// Play Games can throw: the Settings row must never hang or crash.
class _ThrowingCloud implements CloudSave {
  _ThrowingCloud({this.availableThrows = false});

  final bool availableThrows;
  int interactiveSignIns = 0;

  @override
  Future<bool> available() async {
    if (availableThrows) throw StateError('play games');
    return true;
  }

  @override
  Future<bool> signIn({bool interactive = false}) async {
    if (!interactive) return false;
    interactiveSignIns++;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    throw StateError('sign in');
  }

  @override
  Future<String?> load() async => null;

  @override
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  }) async => false;
}

void main() {
  Future<void> openSettings(WidgetTester tester, AppHarness h) async {
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
  }

  // Not the ring around the Town Level.
  final spinner = find.descendant(
    of: find.byType(CloudSaveTile),
    matching: find.byType(CircularProgressIndicator),
  );

  testWidgets('a failed sign-in stops the spinner and says so', (tester) async {
    final cloud = _ThrowingCloud();
    final h = AppHarness(save: quietGame(), cloud: cloud);
    await openSettings(tester, h);
    final action = find.byKey(const Key('cloud-save-action'));
    await h.scrollTo(tester, action);
    await tester.tap(action);
    await tester.pump();
    expect(spinner, findsOneWidget);
    // A second tap while working does nothing.
    expect(action, findsNothing);
    await h.settle(tester);
    expect(spinner, findsNothing);
    expect(
      find.text(
        'Couldn’t reach the cloud. Check your internet, then try again.',
      ),
      findsOneWidget,
    );
    expect(action, findsOneWidget);
    expect(cloud.interactiveSignIns, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an error while checking hides the row', (tester) async {
    final h = AppHarness(
      save: quietGame(),
      cloud: _ThrowingCloud(availableThrows: true),
    );
    await openSettings(tester, h);
    expect(find.byKey(const Key('cloud-save')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
