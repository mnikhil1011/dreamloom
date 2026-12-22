import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Where one rectangle landed when packing an atlas.
class PackedRect {
  const PackedRect(this.page, this.rect);
  final int page;
  final ui.Rect rect;
}

/// A simple shelf packer: rectangles sorted tallest-first fill rows left
/// to right, rows stack downwards, and a new page starts when one is full.
/// The sprites of a pack are few (1–40) and similar in size, so a shelf
/// packer wastes little and is easy to reason about.
class ShelfPacker {
  ShelfPacker({this.maxSize = 2048, this.padding = 2});

  /// Page side limit. 2048 is safe on every GLES 2/3 GPU Android 7 ships.
  final int maxSize;

  /// Empty pixels around every rect, so `FilterQuality.medium` never
  /// samples a neighbour.
  final int padding;

  /// The packed position of each input size, in input order, and the page
  /// sizes used.
  (List<PackedRect>, List<ui.Size>) pack(List<ui.Size> sizes) {
    final order = List<int>.generate(sizes.length, (i) => i)
      ..sort((a, b) => sizes[b].height.compareTo(sizes[a].height));
    final out = List<PackedRect?>.filled(sizes.length, null);
    final pages = <ui.Size>[];
    var page = 0;
    var x = 0.0, y = 0.0, shelf = 0.0, usedW = 0.0;
    void closePage() {
      pages.add(ui.Size(usedW, y + shelf));
    }

    for (final i in order) {
      final w = math.min(
        sizes[i].width.ceilToDouble(),
        maxSize - 2.0 * padding,
      );
      final h = math.min(
        sizes[i].height.ceilToDouble(),
        maxSize - 2.0 * padding,
      );
      final pw = w + 2 * padding, ph = h + 2 * padding;
      if (x + pw > maxSize) {
        x = 0;
        y += shelf;
        shelf = 0;
      }
      if (y + ph > maxSize) {
        closePage();
        page++;
        x = 0;
        y = 0;
        shelf = 0;
        usedW = 0;
      }
      out[i] = PackedRect(
        page,
        ui.Rect.fromLTWH(x + padding, y + padding, w, h),
      );
      x += pw;
      shelf = math.max(shelf, ph);
      usedW = math.max(usedW, x);
    }
    if (sizes.isNotEmpty) closePage();
    return (out.cast<PackedRect>(), pages);
  }
}

/// A coarse alpha mask (32×32 cells) of a sprite, for hit-testing taps on
/// the visible pixels rather than the bounding box.
class HitMask {
  HitMask(this.rows);

  static const int cells = 32;

  /// Builds the mask from straight or premultiplied RGBA bytes. A cell is
  /// solid when any of its pixels has alpha above [threshold].
  factory HitMask.fromRgba(
    Uint8List rgba,
    int width,
    int height, {
    int threshold = 40,
  }) {
    final rows = Uint32List(cells);
    for (var y = 0; y < height; y++) {
      final cy = y * cells ~/ height;
      var row = rows[cy];
      final base = y * width * 4;
      for (var x = 0; x < width; x++) {
        if (rgba[base + x * 4 + 3] > threshold) {
          row |= 1 << (x * cells ~/ width);
        }
      }
      rows[cy] = row;
    }
    return HitMask(rows);
  }

  /// A full rectangle (used when no pixels could be read).
  factory HitMask.solid() =>
      HitMask(Uint32List(cells)..fillRange(0, cells, 0xFFFFFFFF));

  final Uint32List rows;

  /// Whether the point (u, v), in 0..1 of the sprite's width and height,
  /// is on a solid cell. With [slop] > 0 the neighbouring cells count too,
  /// which makes thin things (lamp posts, walkers) easier to hit.
  bool hit(double u, double v, {int slop = 1}) {
    if (u < 0 || v < 0 || u >= 1 || v >= 1) return false;
    final cx = (u * cells).floor(), cy = (v * cells).floor();
    for (var y = cy - slop; y <= cy + slop; y++) {
      if (y < 0 || y >= cells) continue;
      for (var x = cx - slop; x <= cx + slop; x++) {
        if (x < 0 || x >= cells) continue;
        if (rows[y] & (1 << x) != 0) return true;
      }
    }
    return false;
  }

  /// Fraction of solid cells (for tests and debugging).
  double get coverage {
    var n = 0;
    for (final r in rows) {
      var v = r;
      while (v != 0) {
        v &= v - 1;
        n++;
      }
    }
    return n / (cells * cells);
  }
}

/// One layer of a sprite inside an atlas page.
class AtlasRegion {
  const AtlasRegion({
    required this.page,
    required this.rect,
    required this.pixelScale,
    this.origin = ui.Offset.zero,
  });

  final ui.Image page;

  /// Where it sits in [page], in page pixels.
  final ui.Rect rect;

  /// Page pixels per full-size sprite pixel (the decode scale, smaller
  /// still for the half-resolution soft glow).
  final double pixelScale;

  /// The full-size sprite pixel at the region's top-left corner. Zero for
  /// colour and sharp glow; negative for the padded soft glow.
  final ui.Offset origin;
}
