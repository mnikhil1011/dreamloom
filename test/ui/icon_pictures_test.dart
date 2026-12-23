import 'dart:io';

import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A small live-drawn gradient icon froze the Android 11 to 17 emulators at
/// launch (1.5), so icons with one are shown as pictures.
void main() {
  test('every icon with a gradient has a picture', () {
    for (final f in Directory('assets/svg').listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last.replaceAll('.svg', '');
      // The launcher icon is made by Android's own tools, not by the game.
      if (name.startsWith('launcher_')) continue;
      if (f.readAsStringSync().contains('Gradient')) {
        expect(GameIcon.pictures, contains(name));
      }
    }
    for (final name in GameIcon.pictures) {
      expect(File('assets/icons/$name.png').existsSync(), isTrue);
    }
  });

  testWidgets('the dreamlight icon is a picture at every size', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            GameIcon('cur_dreamlight', size: 17),
            GameIcon('cur_dreamlight', size: 40),
          ],
        ),
      ),
    );
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.byKey(const Key('icon-fallback')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
