import 'package:dreamloom/ui/widgets/town_backdrop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('loading shows progress; a failure offers Retry', (tester) async {
    var tries = 0;
    await tester.pumpWidget(
      const MaterialApp(home: TownBackdrop(message: 'Loading')),
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: TownBackdrop(message: 'Failed', onRetry: () => tries++),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.tap(find.byKey(const Key('town-retry')));
    expect(tries, 1);
  });
}
