import 'dart:io';

import 'package:dreamloom/ui/screens/settings_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA: Settings shows a Music switch only when the app actually plays
/// music, i.e. something outside music_service.dart creates the
/// MusicService. Otherwise the switch does nothing.
void main() {
  test('the Music switch is shown only once music is wired in', () {
    final wired = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              f.path.endsWith('.dart') &&
              !f.path.endsWith('music_service.dart'),
        )
        .any((f) => f.readAsStringSync().contains('MusicService('));
    expect(
      hasMusic,
      wired,
      reason: wired
          ? 'Music is wired in: show the switch (hasMusic = true).'
          : 'Nothing creates a MusicService, so the Music switch would '
                'do nothing: keep hasMusic false until it is wired in.',
    );
  });
}
