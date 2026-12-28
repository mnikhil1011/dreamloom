import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/config/events.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2.0: an event's picture stands on dark cards and badges. What is drawn in
/// the dark outline colour doesn't show there, so the rest has to be enough.
void main() {
  testWidgets('every picture of an event shows on a dark ground', (
    tester,
  ) async {
    for (final icon in GameEvents.icons) {
      // Of 9216 pixels; the leanest, a gull, has 481.
      final shows = await tester.runAsync(() async {
        final svg = File('assets/svg/$icon.svg').readAsStringSync();
        final info = await vg.loadPicture(SvgStringLoader(svg), null);
        final image = await info.picture.toImage(96, 96);
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        var count = 0;
        for (var i = 0; i < 96 * 96; i++) {
          final light =
              data.getUint8(i * 4) +
              data.getUint8(i * 4 + 1) +
              data.getUint8(i * 4 + 2);
          if (light >= 330) count++;
        }
        info.picture.dispose();
        image.dispose();
        return count;
      });
      expect(shows, greaterThan(450), reason: icon);
    }
  });
}
