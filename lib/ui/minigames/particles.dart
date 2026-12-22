import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// A fixed pool of short-lived sparks drawn additively. Nothing is
/// allocated per frame: every particle lives in preallocated arrays and a
/// new burst reuses the oldest slots when the pool is full.
class ParticlePool {
  ParticlePool({this.capacity = 160})
    : _x = Float32List(capacity),
      _y = Float32List(capacity),
      _vx = Float32List(capacity),
      _vy = Float32List(capacity),
      _life = Float32List(capacity),
      _max = Float32List(capacity),
      _size = Float32List(capacity),
      _color = Int32List(capacity);

  final int capacity;
  final Float32List _x, _y, _vx, _vy, _life, _max, _size;
  final Int32List _color;
  int _next = 0;
  int _seed = 12345;
  final _paint = ui.Paint()..blendMode = ui.BlendMode.plus;

  /// Particles alive now.
  int get alive {
    var n = 0;
    for (var i = 0; i < capacity; i++) {
      if (_life[i] > 0) n++;
    }
    return n;
  }

  // A tiny LCG: bursts look random but cost nothing and are repeatable.
  double _r() {
    _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
    return _seed / 0x7fffffff;
  }

  /// [count] sparks from ([x], [y]) (screen pixels) flying outwards at up
  /// to [speed] px/s.
  void burst(
    double x,
    double y, {
    int count = 12,
    double speed = 220,
    double size = 4,
    double life = 0.6,
    ui.Color color = const ui.Color(0xFFFFE7A3),
    double gravity = 0,
  }) {
    for (var k = 0; k < count; k++) {
      final i = _next;
      _next = (_next + 1) % capacity;
      final a = _r() * math.pi * 2;
      final s = speed * (0.35 + 0.65 * _r());
      _x[i] = x;
      _y[i] = y;
      _vx[i] = math.cos(a) * s;
      _vy[i] = math.sin(a) * s - gravity * 0.3;
      _max[i] = life * (0.7 + 0.6 * _r());
      _life[i] = _max[i];
      _size[i] = size * (0.6 + 0.8 * _r());
      _color[i] = color.toARGB32();
    }
  }

  void update(double dt, {double drag = 2.2, double gravity = 0}) {
    final keep = math.exp(-drag * dt);
    for (var i = 0; i < capacity; i++) {
      if (_life[i] <= 0) continue;
      _life[i] -= dt;
      _vx[i] *= keep;
      _vy[i] = _vy[i] * keep + gravity * dt;
      _x[i] += _vx[i] * dt;
      _y[i] += _vy[i] * dt;
    }
  }

  void paint(ui.Canvas canvas) {
    for (var i = 0; i < capacity; i++) {
      final l = _life[i];
      if (l <= 0) continue;
      final t = (l / _max[i]).clamp(0.0, 1.0);
      final c = ui.Color(_color[i]);
      _paint.color = c.withValues(alpha: c.a * t);
      canvas.drawCircle(
        ui.Offset(_x[i], _y[i]),
        _size[i] * (0.4 + 0.6 * t),
        _paint,
      );
    }
  }

  void clear() {
    for (var i = 0; i < capacity; i++) {
      _life[i] = 0;
    }
  }
}

/// A pool of floating labels ("+20", "Perfect!"): each label's text is
/// laid out once and cached, so drawing one costs a translate and a paint.
class FloatingLabels {
  FloatingLabels({this.capacity = 10});

  final int capacity;
  late final _text = List<String?>.filled(capacity, null);
  late final _x = Float32List(capacity);
  late final _y = Float32List(capacity);
  late final _life = Float32List(capacity);
  int _next = 0;
  final _cache = <String, ui.Paragraph>{};

  ui.Paragraph _paragraph(String text, ui.Color color, double size) {
    final key = '$text|${color.toARGB32()}|$size';
    return _cache[key] ??= () {
      final b =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(
                textAlign: ui.TextAlign.center,
                fontFamily: 'Baloo2',
                fontSize: size,
                fontWeight: ui.FontWeight.w800,
              ),
            )
            ..pushStyle(
              ui.TextStyle(
                color: color,
                fontFamily: 'Baloo2',
                fontSize: size,
                fontWeight: ui.FontWeight.w800,
                fontVariations: [const ui.FontVariation('wght', 800)],
                shadows: const [
                  ui.Shadow(color: ui.Color(0xAA14123A), blurRadius: 6),
                ],
              ),
            )
            ..addText(text);
      return b.build()..layout(const ui.ParagraphConstraints(width: 220));
    }();
  }

  late final _colors = List<ui.Color>.filled(
    capacity,
    const ui.Color(0xFFFFFFFF),
  );
  late final _sizes = Float32List(capacity);

  void add(
    String text,
    double x,
    double y, {
    ui.Color color = const ui.Color(0xFFFFE7A3),
    double size = 22,
  }) {
    final i = _next;
    _next = (_next + 1) % capacity;
    _text[i] = text;
    _x[i] = x;
    _y[i] = y;
    _life[i] = 0.9;
    _colors[i] = color;
    _sizes[i] = size;
  }

  void update(double dt) {
    for (var i = 0; i < capacity; i++) {
      if (_life[i] <= 0) continue;
      _life[i] -= dt;
      _y[i] -= 46 * dt;
    }
  }

  void paint(ui.Canvas canvas) {
    for (var i = 0; i < capacity; i++) {
      final l = _life[i];
      final t = _text[i];
      if (l <= 0 || t == null) continue;
      final a = (l / 0.9).clamp(0.0, 1.0);
      final p = _paragraph(t, _colors[i], _sizes[i]);
      // Pops in, then shrinks away (no per-label layer for a fade).
      final grow = l > 0.75 ? 0.7 + (0.9 - l) * 2 : 0.6 + 0.4 * a;
      canvas
        ..save()
        ..translate(_x[i], _y[i])
        ..scale(grow.clamp(0.6, 1.0))
        ..drawParagraph(p, ui.Offset(-110, -p.height / 2))
        ..restore();
    }
  }

  int get alive {
    var n = 0;
    for (var i = 0; i < capacity; i++) {
      if (_life[i] > 0) n++;
    }
    return n;
  }
}

/// Soft round glows, rendered once per colour into a small image and then
/// stretched: smooth gradients without a blur or a new shader per frame.
abstract final class SoftGlow {
  static final _cache = <int, ui.Image>{};
  static final _paint = ui.Paint()..filterQuality = ui.FilterQuality.low;
  static const double _size = 96;

  static ui.Image of(ui.Color c) => _cache[c.toARGB32()] ??= () {
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const centre = ui.Offset(_size / 2, _size / 2);
    canvas.drawCircle(
      centre,
      _size / 2,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          centre,
          _size / 2,
          [c, c.withValues(alpha: c.a * 0.35), c.withValues(alpha: 0)],
          [0, 0.4, 1],
        ),
    );
    return rec.endRecording().toImageSync(_size.toInt(), _size.toInt());
  }();

  /// A glow of [color] with [radius] around [centre]; added light unless
  /// [mode] says otherwise.
  static void draw(
    ui.Canvas canvas,
    ui.Color color,
    ui.Offset centre,
    double radius, {
    double opacity = 1,
    ui.BlendMode mode = ui.BlendMode.plus,
  }) {
    final img = of(color);
    _paint
      ..blendMode = mode
      ..color = ui.Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0));
    canvas.drawImageRect(
      img,
      const ui.Rect.fromLTWH(0, 0, _size, _size),
      ui.Rect.fromCircle(center: centre, radius: radius),
      _paint,
    );
  }
}
