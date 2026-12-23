import 'dart:io';

import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/ui/home/ask_luma.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/station_pictures.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/ui/islands/keeper_lines.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// A missing picture only leaves an empty space in the game, so every name
/// the menus can ask for is checked here.
void main() {
  void there(String name) =>
      expect(File(IslandPic.asset(name)).existsSync(), isTrue, reason: name);

  test('stations, their next looks and their keepers', () {
    for (final (i, town) in Towns.all.indexed) {
      final g = quietGame().copyWith(town: i);
      for (final id in StationId.values) {
        there(stationPicture(g, StationRef(id)));
        for (final level in Tiers.levels) {
          if (Tiers.doubles.containsKey(id)) there(lookPicture(g, id, level));
          there(keeperPicture(id, level));
        }
      }
      there(townPicture(town.twist));
    }
  });

  test('Luma’s lessons and the island keepers', () {
    for (final l in Lessons.all) {
      there(lessonPicture(l.id));
    }
    for (final (picture, _, _) in KeeperLines.all.values) {
      there(picture);
    }
    for (final p in ['folk/villager_mint_idle', 'menu_boost']) {
      there(p);
    }
  });
}
