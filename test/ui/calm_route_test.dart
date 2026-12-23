import 'dart:io';

import 'package:dreamloom/ui/widgets/calm_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// QA finding 66: the standard page change over the Sleepsea crashed
/// emulators. Pages fade in over a page that is left as it is.
void main() {
  testWidgets('only the new page fades; the one below is not redrawn '
      'through a layer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context)
                .push(CalmRoute<void>(builder: (_) => const Text('new page'))),
            child: const Text('old page'),
          ),
        ),
      ),
    );
    double fade(String text) => tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text(text, skipOffstage: false),
            matching: find.byType(FadeTransition, skipOffstage: false),
          ),
        )
        .fold(1, (a, f) => a * f.opacity.value);
    final before = tester.getTopLeft(find.text('old page'));
    await tester.tap(find.text('old page'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(fade('new page'), inExclusiveRange(0, 1));
    expect(fade('old page'), 1);
    expect(tester.getTopLeft(find.text('old page')), before);
    await tester.pumpAndSettle();
    expect(find.text('old page'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('old page'), findsOneWidget);
  });

  test('no page uses the standard page change', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(
        f.readAsStringSync(),
        isNot(contains('MaterialPageRoute')),
        reason: f.path,
      );
    }
  });
}
