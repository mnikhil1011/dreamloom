import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// QA 1.6 review: the first ride evicted its big pictures by their asset,
/// but they are cached under their decoded size, so nothing was freed.
void main() {
  testWidgets('a picture seen once leaves the memory', (tester) async {
    final cache = PaintingBinding.instance.imageCache..clear();
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            IslandPic('drift_station', height: 92),
            IslandPic('drift_station', height: 140),
          ],
        ),
      ),
    );
    for (final e in find.byType(Image).evaluate().toList()) {
      await tester.runAsync(() => precacheImage((e.widget as Image).image, e));
    }
    expect(cache.currentSize, 2);
    await tester.pumpWidget(const SizedBox());
    IslandPic.evict('drift_station');
    expect(cache.currentSize, 0);
  });
}
