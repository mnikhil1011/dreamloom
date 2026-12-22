import 'dart:io';

import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:dreamloom/ui/world/sprite_manifest.dart';
import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

void main() {
  final m = loadManifest();

  test('the manifest lists the 1.3 sprite set', () {
    expect(m.length, greaterThanOrEqualTo(450));
    final luma = m['luma_idle_0']!;
    expect(luma.ppu, 240);
    expect(luma.glow, isTrue);
    expect(luma.colorAsset, 'assets/3d/webp/luma/luma_idle_0.webp');
    expect(m['ground_meadow']!.ppu, 160);
    expect(m['loom_workshop_3']!.roof, isTrue);
    expect(m['story_1_dim_town']!.caption, isNotEmpty);
  });

  test('every manifest sprite ships as WebP with its layers', () {
    for (final s in m.sprites.values) {
      expect(File(s.colorAsset).existsSync(), isTrue, reason: s.colorAsset);
      if (s.glow) {
        expect(File(s.glowAsset).existsSync(), isTrue, reason: s.glowAsset);
      }
      if (s.roof) {
        expect(File(s.roofAsset).existsSync(), isTrue, reason: s.roofAsset);
      }
    }
  });

  test('every sprite the code refers to exists', () {
    final missing = [
      for (final n in allReferencedSprites)
        if (!m.contains(n)) n,
    ];
    expect(missing, isEmpty);
    final scene = lanternSquareDemo();
    final demoMissing = [
      for (final n in scene.spriteNames)
        if (!m.contains(n)) n,
    ];
    expect(demoMissing, isEmpty);
    for (final n in scene.spriteNames) {
      expect(supersededSprites, isNot(contains(n)));
    }
  });

  test('the superseded Mage helper is gone', () {
    expect(m.sprites.keys.where((k) => k.startsWith('helper_')), isEmpty);
    expect(Directory('assets/3d/webp/helpers').existsSync(), isFalse);
    expect(
      File('assets/3d/src/kaykit_adventurers/Mage.glb').existsSync(),
      isFalse,
    );
  });

  test('pubspec bundles every WebP folder and the manifest', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- $spriteManifestAsset'));
    final folders = {for (final s in m.sprites.values) s.folder};
    for (final f in folders) {
      expect(pubspec, contains('- $spriteWebpRoot$f/'), reason: f);
    }
  });

  test('sprite families group animation frames and tiers', () {
    expect(spriteFamily('villager_blue_walk_3'), 'villager_blue');
    expect(spriteFamily('villager_blue_idle'), 'villager_blue');
    expect(spriteFamily('wellkeeper_l25_walk_0'), 'wellkeeper_l25');
    expect(spriteFamily('loom_workshop_2'), 'loom_workshop');
    expect(spriteFamily('luma_talk'), 'luma');
    expect(m['luma_portrait']!.pack, 'luma/luma_portrait');
    expect(m['loom_workshop_3']!.pack, 'showpieces/loom_workshop_3');
    expect(spriteFamily('harbour_workshop_t3'), 'harbour_workshop');
    expect(m['tree_pine']!.pack, 'props');
    expect(m['villager_mint_walk_1']!.isWalker, isTrue);
    expect(m['moon_well']!.isWalker, isFalse);
  });

  test('keeper outfits switch at levels 5, 10 and 25', () {
    expect(keeperOutfit(1), 1);
    expect(keeperOutfit(4), 1);
    expect(keeperOutfit(5), 5);
    expect(keeperOutfit(24), 10);
    expect(keeperOutfit(99), 25);
    expect(
      SpriteAnims.keeperWalk(KeeperRole.warden, 12).first,
      'warden_l10_walk_0',
    );
  });

  test('every district has sprites and a decode estimate', () {
    for (final d in WorldDistrict.values) {
      final names = districtSprites[d]!;
      expect(names, isNotEmpty, reason: '$d');
      expect(m.decodedBytes(names), greaterThan(0));
    }
  });
}
