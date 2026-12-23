import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android closes and reopens the game's screen on every change of the
/// phone that the game doesn't list as its own to handle: the player sees
/// the game start again. On Android 14 a new list of resource paths (a theme
/// or wallpaper change does it) did that seconds after opening.
void main() {
  test('a change of the phone never restarts the game', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final listed = RegExp('configChanges="([^"]+)"')
        .firstMatch(manifest)!
        .group(1)!
        .split('|')
        .toSet();
    expect(
      listed,
      containsAll([
        'assetsPaths', // wallpaper colours, themes
        'mcc', 'mnc', // SIM card, roaming, flight mode
        'keyboard', 'keyboardHidden', 'navigation', // Bluetooth keyboards
        'touchscreen', 'colorMode', // docks and other screens
        'orientation', 'screenSize', 'smallestScreenSize', 'screenLayout',
        'density', 'fontScale', 'fontWeightAdjustment', 'uiMode',
        'locale', 'layoutDirection', 'grammaticalGender',
      ]),
    );
  });
}
