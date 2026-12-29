import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// What Google Play takes: the lengths of the texts and the shape of the
/// pictures. A picture that can be see-through is refused.
void main() {
  final listing = File('store/listing.md').readAsStringSync();
  String field(String name) => RegExp(
    '^\\| ${RegExp.escape(name)} \\| (.+) \\|\$',
    multiLine: true,
  ).firstMatch(listing)!.group(1)!;

  test('the texts fit', () {
    expect(field('App name (max 30)'), 'Dreamloom: Idle Dream Town');
    expect(field('App name (max 30)').length, lessThanOrEqualTo(30));
    expect(field('Short description (max 80)').length, lessThanOrEqualTo(80));
    final full = File('store/description.txt').readAsStringSync();
    expect(full.length, inInclusiveRange(500, 4000));
    // Not in a store build unless SOCIAL is on.
    expect(full.toLowerCase(), isNot(contains('clan')));
  });

  void picture(String path, int width, int height) {
    final bytes = File(path).readAsBytesSync();
    final head = ByteData.sublistView(bytes, 0, 33);
    expect(head.getUint32(16), width, reason: path);
    expect(head.getUint32(20), height, reason: path);
    // Eight bits each of red, green and blue, and nothing else.
    expect((head.getUint8(24), head.getUint8(25)), (8, 2), reason: path);
    expect(bytes.length, lessThan(8 << 20), reason: path);
  }

  test('the pictures are the right size and never see-through', () {
    picture('store/feature_graphic.png', 1024, 500);
    picture('store/icon_512.png', 512, 512);
    final shots = [
      for (final f in Directory('store/screenshots').listSync())
        f.path.split('/').last,
    ]..sort();
    expect(shots.length, inInclusiveRange(2, 8));
    for (final s in shots) {
      picture('store/screenshots/$s', 1080, 1920);
      expect(listing, contains('| $s |'));
    }
  });
}
