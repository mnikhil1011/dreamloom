import 'dart:async';

import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/ui/screens/event_screen.dart';
import 'package:dreamloom/ui/screens/moon_tree_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

void main() {
  Finder key(String k) => find.byKey(Key(k));
  final grown = {
    for (final n in MoonTree.nodes)
      if (n.branch == SkillBranch.income) n.id,
  };

  testWidgets('a finished branch sells Moonlit ranks', (tester) async {
    final h = AppHarness(
      save: quietGame().copyWith(dawnCount: 12, shards: 160, skills: grown),
    );
    await h.pump(tester);
    unawaited(MoonTreeScreen.open(tester.element(find.byTooltip('Journal'))));
    await h.settle(tester);
    expect(find.text('Moonlit ranks: one ready'), findsOneWidget);
    await h.tap(tester, 'open-ranks');
    expect(find.text('Income · rank 0'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Grow \d+ more')), findsWidgets);
    await h.tap(tester, 'rank-buy-income');
    if (key('spend-yes').evaluate().isNotEmpty) {
      await h.tap(tester, 'spend-yes');
    }
    expect(h.game.moonRanks, {'income': 1});
    expect(h.game.shards, 10);
    expect(find.text('Income · rank 1'), findsOneWidget);
    expect(find.textContaining('more shards'), findsOneWidget);
  });

  testWidgets('no rank button before a branch is finished', (tester) async {
    final h = AppHarness(save: quietGame().copyWith(dawnCount: 2));
    await h.pump(tester);
    unawaited(MoonTreeScreen.open(tester.element(find.byTooltip('Journal'))));
    await h.settle(tester);
    expect(key('open-ranks'), findsNothing);
  });

  testWidgets('the Star Shower has its own looms and words', (tester) async {
    final e = GameEvents.edition(1);
    final at = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);
    final h = AppHarness(save: quietGame(now: at))..clock.set(at);
    await h.pump(tester);
    unawaited(EventScreen.open(tester.element(find.byTooltip('Journal'))));
    await h.settle(tester);
    expect(find.text('Star Shower'), findsWidgets);
    expect(find.textContaining('Sparks'), findsWidgets);
    expect(h.game.event?.id, e.id);
    await h.scrollTo(tester, key('event-goal-0'));
    expect(find.textContaining(RegExp('^Catch .* sparkles')), findsWidgets);
    expect(find.textContaining('lantern'), findsNothing);
  });
}
