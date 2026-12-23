import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/ui/islands/keeper_lines.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every island has a keeper with a line for each step', () {
    expect(KeeperLines.all.keys, containsAll(IslandId.values));
    for (final (_, name, lines) in KeeperLines.all.values) {
      expect(name, isNotEmpty);
      for (final l in lines) {
        expect(l.length, lessThanOrEqualTo(80), reason: l);
      }
    }
    expect(
      KeeperLines.all[IslandId.sleepsea]!.$3.length,
      Sleepsea.layers.length,
    );
    expect(Dunes.ringStars.length, greaterThanOrEqualTo(5));
  });
}
