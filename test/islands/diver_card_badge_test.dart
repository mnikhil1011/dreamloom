import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/helper_cards.dart';
import 'package:dreamloom/ui/widgets/content_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA 1.6: a diver's card is leveled up in the Sleepsea's Station, so the
/// town's Keepers tab must not count it: nothing there could clear it.
void main() {
  test('the Keepers badge counts keepers, not divers', () {
    final base = quietGame().copyWith(cards: const {});
    final diver = Sleepsea.crew.first.id;
    var g = HelperCards.add(base, diver, Rarity.common, 200);
    expect(HelperCards.canLevelUp(g, diver), isTrue);
    expect(Claimables.of(g).cardsReady, 0);

    g = HelperCards.add(g, Towns.allLooms.first.id, Rarity.common, 200);
    expect(Claimables.of(g).cardsReady, 1);
  });
}
