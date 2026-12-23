import 'dart:async';
import 'dart:typed_data';

import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart';

void main() {
  testWidgets('the town says it is loading until its pictures are here', (
    tester,
  ) async {
    final gate = Completer<void>();
    final bank = SpriteBank(
      manifest: loadManifest(),
      loader: (asset) async {
        await gate.future;
        return Uint8List(0); // nothing can be decoded: it still ends
      },
    );
    addTearDown(bank.dispose);
    const names = ['moon_well', 'luma_idle_3'];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TownLoading(bank: bank, names: () => names),
        ),
      ),
    );
    unawaited(bank.ensure(names));
    await tester.pump();
    expect(find.byKey(const Key('town-loading')), findsOneWidget);
    expect(tester.widget<SoftBar>(find.byType(SoftBar)).value, 0);
    gate.complete();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.byKey(const Key('town-loading')), findsNothing);
  });

  testWidgets('no "+1/s" before anything earns by itself', (tester) async {
    final h = AppHarness(save: freshGame());
    await h.pump(tester);
    String line() => tester.widget<Text>(find.byKey(const Key('income'))).data!;
    expect(line(), 'Earns when you tap');
  });
}
