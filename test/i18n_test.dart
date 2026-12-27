import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/core/i18n.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/companions/companion_nook.dart';
import 'package:dreamloom/ui/home/ask_luma.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/minigames/minigames_sheet.dart';
import 'package:dreamloom/ui/screens/achievements_sheet.dart';
import 'package:dreamloom/ui/screens/cards_sheet.dart';
import 'package:dreamloom/ui/screens/collections_sheet.dart';
import 'package:dreamloom/ui/screens/friends_sheet.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:dreamloom/ui/screens/journal_sheet.dart';
import 'package:dreamloom/ui/screens/missions_sheet.dart';
import 'package:dreamloom/ui/screens/moon_tree_screen.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../tool/i18n.dart';
import 'helpers/app_harness.dart';
import 'home/home_test_utils.dart';

/// 1.5: every text of the game is in a translation file, and reaches the
/// screen through it.
void main() {
  final english = (jsonDecode(File(englishFile).readAsStringSync()) as Map)
      .cast<String, String>();

  tearDown(() => I18n.use('en', const {}));

  test('the little people have one name: helpers (1.8)', () {
    expect(
      english.keys.where(
        (k) => RegExp(r'\bworkers?\b', caseSensitive: false).hasMatch(k),
      ),
      isEmpty,
    );
  });

  test('en.json lists every text (run: dart run tool/i18n.dart)', () {
    expect(File(englishFile).readAsStringSync(), englishJson());
  });

  test('every language has a file with the same texts and slots', () {
    final slot = RegExp(r'\{\w+\}');
    for (final code in I18n.languages.keys) {
      final table = (jsonDecode(
        File(I18n.asset(code)).readAsStringSync(),
      ) as Map).cast<String, String>();
      expect(table.keys.toSet(), english.keys.toSet(), reason: code);
      for (final e in table.entries) {
        expect(
          slot.allMatches(e.value).map((m) => m[0]).toSet(),
          slot.allMatches(e.key).map((m) => m[0]).toSet(),
          reason: '$code: ${e.key}',
        );
      }
    }
  });

  group('tr', () {
    test('fills slots in any order and translates names inside', () {
      I18n.use('xx', {
        'Hire {0} for {1}': '{1}: {0}!',
        'Flying dreams': 'Sogni di volo',
      });
      expect(tr('Hire {0} for {1}', ['Pip', 40]), '40: Pip!');
      expect(tr('Hire {0} for {1}', ['flying dreams', 2]), '2: Sogni di volo!');
      expect(tr('Not translated {0}', [1]), 'Not translated 1');
      expect(tr('A {5} slot', [1]), 'A {5} slot');
      expect(trn(null), isNull);
    });

    test('the language follows the phone unless one is chosen', () {
      expect(I18n.pick('', ['fr', 'en']), 'en');
      expect(I18n.pick('', ['fr']), 'en');
      expect(I18n.pick('en', ['fr']), 'en');
      expect(I18n.pick('klingon', ['fr']), 'en');
    });
  });

  // A made-up language: every known text in brackets. Whatever shows words
  // without them never went through the file.
  group('nothing is left in English', () {
    final pseudo = {for (final e in english.entries) e.key: '⟦${e.value}⟧'};

    // Codes, links and the version are the same in every language.
    final same = RegExp(
      r'DREAM-|^Sleepy Otter 214|https?://|^Dreamloom |^Lv \d|^[\d.,KMBTa-z/x+ ]*$',
    );
    final found = <String>{};
    tearDown(found.clear);
    void look(WidgetTester tester, String where) {
      final left = <String>{};
      for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
        final t = w.text.toPlainText(includePlaceholders: false).trim();
        if (!RegExp('[A-Za-z]{3,}').hasMatch(t) || t.contains('⟦')) continue;
        if (!same.hasMatch(t)) left.add(t);
      }
      found.addAll(left.map((t) => '$where: $t'));
    }

    void check(WidgetTester tester, String where) {
      look(tester, where);
      expect(found, isEmpty);
    }

    testWidgets('tabs, sheets and settings', (tester) async {
      final h = AppHarness(save: playedFor(const Duration(minutes: 40)));
      await h.pump(tester, width: 411, height: 2400);
      h.c.dismissChest();
      I18n.use('xx', pseudo);
      await h.settle(tester, frames: 20);
      check(tester, 'town');
      for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop']) {
        await h.openTab(tester, '⟦$tab⟧');
        await h.settle(tester, frames: 10);
        check(tester, tab);
      }
    });

    testWidgets('station cards', (tester) async {
      final h = AppHarness(save: playedFor(const Duration(minutes: 40)));
      await h.pump(tester, width: 411, height: 2400);
      h.c.dismissChest();
      I18n.use('xx', pseudo);
      for (final id in ['well', 'loom_0', 'post', 'works', 'market']) {
        h.world.openCard(id);
        await h.settle(tester, frames: 10);
        check(tester, id);
      }
    });

    testWidgets('the Journal and what it opens', (tester) async {
      final h = AppHarness(
        save: playedFor(const Duration(minutes: 90)).copyWith(
          dawnCount: 12,
          shards: 200,
          skills: {
            for (final n in MoonTree.nodes)
              if (n.branch == SkillBranch.income) n.id,
          },
          collection: {for (final d in Collections.earlyDreams) d.id},
        ),
      );
      await h.pump(tester, width: 411, height: 2400);
      h.c.dismissChest();
      await h.settle(tester, frames: 20);
      Social.on = true;
      addTearDown(() => Social.on = false);
      I18n.use('xx', pseudo);
      await h.settle(tester);
      final context = tester.element(find.byType(WorldHome));
      for (final (name, sheet) in <(String, Widget)>[
        ('journal', const JournalSheet()),
        ('missions', const MissionsSheet()),
        ('achievements', const AchievementsSheet()),
        ('collections', const CollectionsSheet()),
        ('cards', const CardsSheet()),
        ('friends', const FriendsSheet()),
        ('social', const SocialSheet()),
        ('ranks', const RankSheet()),
        for (final r in Resource.values) (r.name, ResourceSheet(resource: r)),
        ('ask Luma', const AskLumaSheet()),
        ('skill', SkillDetailSheet(node: MoonTree.nodes.last)),
        ('tree', const MoonTreeScreen()),
        ('minigames', const MinigamesSheet()),
        ('nook', const CompanionNookSheet()),
      ]) {
        unawaited(showGameSheet<void>(context, (_) => sheet));
        await h.settle(tester, frames: 20);
        look(tester, name);
        Navigator.of(context).pop();
        await h.settle(tester, frames: 20);
      }
      expect(found, isEmpty);
    });

    testWidgets('an event', (tester) async {
      final e = GameEvents.edition(1);
      final at = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);
      final h = AppHarness(save: quietGame(now: at))..clock.set(at);
      await h.pump(tester, width: 411, height: 2400);
      I18n.use('xx', pseudo);
      await h.openEvent(tester);
      await h.settle(tester, frames: 20);
      check(tester, 'event');
    });

    testWidgets('the chest, Welcome back and Dawn pop-ups', (tester) async {
      final h = AppHarness(save: playedFor(const Duration(minutes: 90)));
      I18n.use('xx', pseudo);
      await h.pump(tester, width: 411, height: 2400);
      await h.settle(tester, frames: 20);
      check(tester, 'chest');
      h.c.claimChest();
      await h.c.onPause();
      h.clock.advance(const Duration(hours: 5));
      h.c.onResume();
      await h.settle(tester, frames: 40);
      check(tester, 'welcome back');
    });

    testWidgets('the settings sheet redraws in the new language', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester, width: 411, height: 2400);
      await tester.tap(find.byTooltip('Settings'));
      await h.settle(tester, frames: 20);
      I18n.use('xx', pseudo);
      await h.settle(tester);
      check(tester, 'settings');
      await h.tap(tester, 'set-language');
      check(tester, 'language');
      await h.tap(tester, 'language-en');
      expect(h.game.settings.language, 'en');
      expect(GameState.fromJson(h.game.toJson()).settings.language, 'en');
    });
  });
}
