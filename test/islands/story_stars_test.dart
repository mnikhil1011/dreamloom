import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/engine/sea_haul.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/ui/islands/sea/haul_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'sea_test_utils.dart';

/// QA 1.6: a bedtime story's last page pays 15 stars, and nothing said so.
void main() {
  testWidgets('the haul shows the stars of a finished story', (tester) async {
    final h = AppHarness(
      save: atSea(seaMid.copyWith(pages: const {'button': 31, 'lamp': 15})),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 800);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    final after = SeaRules.bring(h.game, const [
      SeaFind(FindKind.page, id: 'lamp'),
    ], 1);
    final haul = SeaHaul.between(h.game, after);
    expect(haul.stars, 15);
    unawaitedShow(tester, haul);
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('haul-page-lamp')), findsOneWidget);
    expect(find.byKey(const Key('haul-stars')), findsOneWidget);
    expect(find.textContaining('+15 stars'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void unawaitedShow(WidgetTester tester, SeaHaul haul) {
  showHaul(
    tester.element(find.byKey(const Key('sea-page'))),
    haul,
    title: 'Back at the station',
  ).ignore();
}
