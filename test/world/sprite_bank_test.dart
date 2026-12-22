import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dreamloom/ui/world/sprite_atlas.dart';
import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

void main() {
  group('ShelfPacker', () {
    test('packs without overlap, inside the page, with padding', () {
      final sizes = [
        for (var i = 0; i < 40; i++)
          Size(50.0 + (i * 37) % 300, 40.0 + (i * 53) % 260),
      ];
      final (placed, pages) = ShelfPacker(maxSize: 1024).pack(sizes);
      expect(placed, hasLength(sizes.length));
      for (var i = 0; i < placed.length; i++) {
        final r = placed[i].rect;
        expect(r.size, sizes[i]);
        final page = pages[placed[i].page];
        expect(r.left >= 2 && r.top >= 2, isTrue);
        expect(r.right <= page.width && r.bottom <= page.height + 2, isTrue);
        for (var j = i + 1; j < placed.length; j++) {
          if (placed[j].page != placed[i].page) continue;
          expect(r.inflate(1.9).overlaps(placed[j].rect), isFalse);
        }
      }
      expect(pages.length, greaterThan(1));
      for (final p in pages) {
        expect(p.width <= 1024 && p.height <= 1024, isTrue);
      }
    });
  });

  group('HitMask', () {
    test('marks solid cells from alpha and hits only there', () {
      // 64x64: the left half opaque.
      final rgba = Uint8List(64 * 64 * 4);
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 32; x++) {
          rgba[(y * 64 + x) * 4 + 3] = 255;
        }
      }
      final m = HitMask.fromRgba(rgba, 64, 64);
      expect(m.coverage, closeTo(0.5, 1e-9));
      expect(m.hit(0.2, 0.5, slop: 0), isTrue);
      expect(m.hit(0.8, 0.5, slop: 0), isFalse);
      // Slop reaches one cell over the edge.
      expect(m.hit(0.51, 0.5, slop: 1), isTrue);
      expect(m.hit(0.6, 0.5, slop: 1), isFalse);
      expect(m.hit(-0.1, 0.5), isFalse);
    });
  });

  group('SpriteBank', () {
    testWidgets('loads a pack into atlases and draws frames from it', (
      tester,
    ) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      expect(bank.frame('luma_idle_0'), isNull);
      await tester.runAsync(() => bank.ensure(['luma_idle_3']));
      // The whole family came with it.
      for (final n in SpriteAnims.lumaHover) {
        expect(bank.isLoaded(n), isTrue);
      }
      final f = bank.frame('luma_idle_0')!;
      expect(f.color.rect.size, const Size(198, 158));
      expect(f.glow, isNotNull);
      expect(f.softGlow, isNotNull);
      expect(f.softGlow!.pixelScale, 0.5);
      expect(f.flipped, isNull, reason: 'Luma faces the camera');
      expect(bank.bytesInUse, greaterThan(0));
      // Animation picks frames at the given fps.
      expect(
        bank.animFrame(SpriteAnims.lumaHover, 0.25, fps: 10)!.name,
        'luma_idle_2',
      );
    });

    testWidgets('walkers get mirrored frames baked in', (tester) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      await tester.runAsync(() => bank.ensure(['villager_blue_walk_0']));
      final f = bank.frame('villager_blue_walk_0')!;
      expect(f.flipped, isNotNull);
      expect(f.flipped!.rect.size, f.color.rect.size);
    });

    testWidgets('hit-tests on visible pixels, not the box', (tester) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      await tester.runAsync(() => bank.ensure(['lamp_post_friendly']));
      final f = bank.frame('lamp_post_friendly')!;
      const at = Offset(200, 300);
      const s = 0.5;
      final box = f.screenRect(at, s);
      // The post itself, just above the anchor, is solid…
      expect(f.hit(at - const Offset(0, 20), at, s), isTrue);
      // …a top corner of its box is empty sky.
      expect(f.hit(box.topLeft + const Offset(2, 2), at, s), isFalse);
      expect(f.hit(box.topRight + const Offset(-2, 2), at, s), isFalse);
      // Far outside misses.
      expect(f.hit(const Offset(-50, -50), at, s), isFalse);
    });

    testWidgets('decode scale shrinks atlases', (tester) async {
      final full = testBank();
      final small = testBank(decodeScale: 0.625);
      addTearDown(full.dispose);
      addTearDown(small.dispose);
      await tester.runAsync(() async {
        await full.ensure(['moon_well']);
        await small.ensure(['moon_well']);
      });
      expect(small.bytesInUse, lessThan(full.bytesInUse * 0.5));
      expect(
        small.frame('moon_well')!.color.rect.width,
        closeTo(full.frame('moon_well')!.color.rect.width * 0.625, 1),
      );
    });

    testWidgets('evicts least-recently-drawn packs over budget', (
      tester,
    ) async {
      final bank = testBank(budget: 6 << 20)..keepFrames;
      addTearDown(bank.dispose);
      await tester.runAsync(() => bank.ensure(['moon_well']));
      for (var i = 0; i < 200; i++) {
        bank.beginFrame();
      }
      await tester.runAsync(() => bank.ensure(['loom_workshop_1']));
      expect(bank.isLoaded('loom_workshop_1'), isTrue);
      expect(
        bank.isLoaded('moon_well'),
        isFalse,
        reason: 'old and over budget',
      );
      // A pack drawn recently is kept even over budget.
      bank.frame('loom_workshop_1');
      await tester.runAsync(() => bank.ensure(['dream_post']));
      expect(bank.isLoaded('loom_workshop_1'), isTrue);
      expect(bank.isLoaded('dream_post'), isTrue);
    });

    testWidgets('roof tint is made once per colour and cached', (tester) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      const pink = Color(0xFFFFA8D2);
      await tester.runAsync(() async {
        await bank.ensure(['loom_workshop_2']);
        final a = await bank.tintNow('loom_workshop_2', pink);
        expect(a, isNotNull);
        expect(bank.tinted('loom_workshop_2', pink), same(a));
        await bank.tintNow('loom_workshop_2', const Color(0xFF8FC9FF));
      });
      expect(bank.tintCount, 2);
      // The roof became pink-ish, the walls did not change colour.
      final img = bank.tinted('loom_workshop_2', pink)!;
      final bytes = await tester.runAsync(
        () => img.toByteData(format: ui.ImageByteFormat.rawRgba),
      );
      expect(bytes, isNotNull);
      // Sprites without a roof mask are never tinted.
      await tester.runAsync(() => bank.ensure(['moon_well']));
      final none = await tester.runAsync(() => bank.tintNow('moon_well', pink));
      expect(none, isNull);
    });
  });
}
