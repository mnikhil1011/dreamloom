import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// The code points the font maps to glyphs, read from its `cmap` table
/// (formats 4 and 12, the ones TrueType fonts use for Unicode).
Set<int> fontCodePoints(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  final tables = d.getUint16(4);
  int? cmap;
  for (var i = 0; i < tables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(rec, rec + 4));
    if (tag == 'cmap') cmap = d.getUint32(rec + 8);
  }
  if (cmap == null) throw StateError('no cmap table');
  final out = <int>{};
  final subtables = d.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final rec = cmap + 4 + i * 8;
    final platform = d.getUint16(rec);
    final encoding = d.getUint16(rec + 2);
    final unicode = platform == 0 || (platform == 3 && encoding != 0);
    if (!unicode) continue;
    final at = cmap + d.getUint32(rec + 4);
    switch (d.getUint16(at)) {
      case 4:
        final segs = d.getUint16(at + 6) ~/ 2;
        final ends = at + 14;
        final starts = ends + segs * 2 + 2;
        final deltas = starts + segs * 2;
        final offsets = deltas + segs * 2;
        for (var s = 0; s < segs; s++) {
          final end = d.getUint16(ends + s * 2);
          final start = d.getUint16(starts + s * 2);
          final delta = d.getInt16(deltas + s * 2);
          final offsetAt = offsets + s * 2;
          final offset = d.getUint16(offsetAt);
          for (var c = start; c <= end && c != 0xFFFF; c++) {
            int glyph;
            if (offset == 0) {
              glyph = (c + delta) & 0xFFFF;
            } else {
              final g = d.getUint16(offsetAt + offset + (c - start) * 2);
              glyph = g == 0 ? 0 : (g + delta) & 0xFFFF;
            }
            if (glyph != 0) out.add(c);
          }
        }
      case 12:
        final groups = d.getUint32(at + 12);
        for (var k = 0; k < groups; k++) {
          final g = at + 16 + k * 12;
          final start = d.getUint32(g);
          final end = d.getUint32(g + 4);
          if (d.getUint32(g + 8) == 0) continue;
          for (var c = start; c <= end; c++) {
            out.add(c);
          }
        }
    }
  }
  return out;
}

final _escape = RegExp(r'\\u(?:([0-9a-fA-F]{4})|\{([0-9a-fA-F]+)\})');

void main() {
  final font = fontCodePoints(
    File('assets/fonts/Baloo2.ttf').readAsBytesSync(),
  );

  test('the cmap reader finds the basics', () {
    for (final c in 'Aaz09.,!?'.runes) {
      expect(font, contains(c));
    }
    expect(font, contains(0x00D7), reason: '×');
    expect(font, isNot(contains(0x2605)), reason: '★ is not in Baloo 2');
  });

  test('every non-ASCII character the game shows is in Baloo 2', () {
    // Text the player sees: screens, config (names, murmurs, achievement
    // text) and the rules and controller that build messages from them.
    final missing = <String>[];
    for (final dir in ['lib/ui', 'lib/config', 'lib/game', 'lib/app']) {
      final files = Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final f in files) {
        final lines = f.readAsLinesSync();
        for (var n = 0; n < lines.length; n++) {
          // Escapes such as \u2605 count too.
          final escaped = _escape
              .allMatches(lines[n])
              .map((m) => int.parse(m.group(1) ?? m.group(2)!, radix: 16));
          for (final c in [...lines[n].runes, ...escaped]) {
            if (c < 128 || font.contains(c)) continue;
            missing.add(
              '${f.path}:${n + 1} U+${c.toRadixString(16).toUpperCase()} '
              '"${String.fromCharCode(c)}"',
            );
          }
        }
      }
    }
    expect(
      missing,
      isEmpty,
      reason:
          'These render as tofu (or a system fallback). Use GameIcon '
          '(cur_star, cur_shard) or a character the font has.',
    );
  });

  test('the credits only use characters in Baloo 2', () {
    final bad = File('CREDITS.md')
        .readAsStringSync()
        .runes
        .where((c) => c >= 128 && !font.contains(c))
        .map(String.fromCharCode)
        .toSet();
    expect(bad, isEmpty);
  });
}
