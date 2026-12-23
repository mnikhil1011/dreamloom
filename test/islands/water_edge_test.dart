import 'dart:ui' as ui;

import 'package:dreamloom/ui/islands/sea/sea_scene.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA finding 67: on phones 411, 412 and 430 wide the water stopped short of
/// the right edge and left a dark wedge there.
void main() {
  for (final width in [
    320.0,
    360.0,
    384.0,
    393.0,
    411.4285714,
    412.0,
    430.0,
    600.0,
    800.0,
  ]) {
    testWidgets('the water reaches both edges at $width', (tester) async {
      const height = 500.0;
      const surface = 120.0;
      final time = ValueNotifier<double>(0);
      addTearDown(time.dispose);
      final rec = ui.PictureRecorder();
      ReefPainter(
        time,
        surface: surface,
        deep: const Color(0xFF3A2F7A),
      ).paint(Canvas(rec), Size(width, height));
      final w = width.floor();
      final data = await tester.runAsync(() async {
        final image = await rec.endRecording().toImage(w, height.toInt());
        return image.toByteData();
      });
      for (final x in [1, w - 2]) {
        for (final y in [140, 200, 300, 450]) {
          final alpha = data!.getUint8((y * w + x) * 4 + 3);
          expect(alpha, greaterThan(250), reason: 'at $x, $y');
        }
      }
    });
  }
}
