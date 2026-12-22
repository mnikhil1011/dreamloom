import 'dart:typed_data';

import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

/// QA: a sprite that fails to load (a missing or corrupt asset, or a
/// decode failure on a low-memory phone) must not throw out of the bank
/// or break other packs.
void main() {
  testWidgets('a failing sprite leaves no pack and no error', (tester) async {
    var decoded = 0;
    Future<Uint8List> flaky(String asset) {
      // The third Luma image fails, after two have been decoded.
      if (asset.contains('luma') && ++decoded == 3) {
        throw StateError('corrupt asset $asset');
      }
      return fileLoader(asset);
    }

    final bank = SpriteBank(
      manifest: loadManifest(),
      loader: flaky,
      budgetBytes: 400 << 20,
    );
    addTearDown(bank.dispose);
    Object? error;
    await tester.runAsync(() async {
      try {
        await bank.ensure(['luma_idle_3']);
      } catch (e) {
        error = e;
      }
    });
    expect(error, isNull, reason: 'the bank reports, not throws');
    expect(bank.isLoaded('luma_idle_3'), isFalse);
    expect(bank.bytesInUse, 0);
    // Other packs still load.
    await tester.runAsync(() => bank.ensure(['lamp_post_friendly']));
    expect(bank.isLoaded('lamp_post_friendly'), isTrue);
  });
}
