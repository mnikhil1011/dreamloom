import 'dart:ui' as ui;

import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/station_pictures.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The looms have the same building, each with a roof of its own colour: in
/// the menus as on the map.
void main() {
  Future<ui.Image> load(WidgetTester tester, String name) async {
    ui.Image? got;
    await tester.runAsync(() async {
      final stream = IslandPic.provider(
        name,
        120,
      ).resolve(ImageConfiguration.empty);
      stream.addListener(ImageStreamListener((i, _) => got = i.image));
      for (var i = 0; i < 200 && got == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    return got!;
  }

  Future<List<int>> bytes(WidgetTester tester, ui.Image i) async =>
      (await tester.runAsync(() => i.toByteData()))!.buffer.asUint8List();

  testWidgets('every loom has its own roof in the menus', (tester) async {
    final g = GameState.initial(0);
    final names = {
      for (var i = 0; i < g.looms.length; i++)
        stationPicture(g, StationRef.loom(i)),
    };
    expect(names, hasLength(g.looms.length));
    final plain = IslandPic.asset(names.first);
    expect(names.map(IslandPic.asset).toSet(), {plain});

    final a = await load(tester, names.first);
    final b = await load(tester, names.last);
    expect((a.width, a.height), (b.width, b.height));
    expect(await bytes(tester, a), isNot(await bytes(tester, b)));
  });

  testWidgets('a building without a roof picture shows as it is', (
    tester,
  ) async {
    final a = await load(tester, 'market/request_board');
    final b = await load(tester, IslandPic.roofed('market/request_board', 0));
    expect(await bytes(tester, a), await bytes(tester, b));
  });
}
