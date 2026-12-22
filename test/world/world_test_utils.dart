import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:dreamloom/ui/world/sprite_manifest.dart';
import 'package:dreamloom/ui/world/world_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads assets straight from the repo (tests run from the project root).
Future<Uint8List> fileLoader(String asset) async =>
    File(asset).readAsBytesSync();

SpriteManifest loadManifest() =>
    SpriteManifest.parse(File(spriteManifestAsset).readAsStringSync());

/// A bank reading files, with a budget big enough for any test scene.
SpriteBank testBank({double decodeScale = 1, int? budget}) => SpriteBank(
  manifest: loadManifest(),
  loader: fileLoader,
  decodeScale: decodeScale,
  budgetBytes: budget ?? 400 << 20,
);

/// Loads a scene's sprites and roof tints for real (outside fake async).
Future<void> preloadScene(
  WidgetTester tester,
  SpriteBank bank,
  WorldScene scene,
) async {
  await tester.runAsync(() async {
    await bank.ensure(scene.spriteNames);
    for (final s in scene.sprites) {
      if (s.tint != null && s.sprite != null) {
        await bank.tintNow(s.sprite!, s.tint!);
      }
    }
  });
}

Future<void> loadFonts() async {
  for (final (family, asset) in [
    ('Baloo2', 'assets/fonts/Baloo2.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    final loader = FontLoader(family)..addFont(rootBundle.load(asset));
    await loader.load();
  }
}

final captureScreens = Platform.environment['CAPTURE_SCREENSHOTS'] == '1';

/// Renders the RepaintBoundary under [key] to a PNG in [dir] (1.4:
/// docs/screens14/; docs/screens13/ stays as the "before") when
/// CAPTURE_SCREENSHOTS=1. Returns the image size.
Future<Size> capture(
  WidgetTester tester,
  Key key,
  String name, {
  double pixelRatio = 3,
  String dir = 'docs/screens14',
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final out = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final size = Size(image.width.toDouble(), image.height.toDouble());
    if (captureScreens) {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory(dir).createSync(recursive: true);
      File('$dir/$name.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    }
    image.dispose();
    return size;
  });
  return out!;
}

/// Lets real async work (image decodes) finish, then pumps.
Future<void> settleReal(WidgetTester tester, {int ms = 300}) async {
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}
