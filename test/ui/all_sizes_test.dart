import 'dart:async';

import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:dreamloom/ui/companions/companion_nook.dart';
import 'package:dreamloom/ui/home/ask_luma.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/home/hud.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/minigames/minigames_sheet.dart';
import 'package:dreamloom/ui/screens/achievements_sheet.dart';
import 'package:dreamloom/ui/screens/cards_sheet.dart';
import 'package:dreamloom/ui/screens/collections_sheet.dart';
import 'package:dreamloom/ui/screens/credits_screen.dart';
import 'package:dreamloom/ui/screens/dialogs.dart';
import 'package:dreamloom/ui/screens/event_screen.dart';
import 'package:dreamloom/ui/screens/friends_sheet.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:dreamloom/ui/social/visit_screen.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/ui/screens/journal_sheet.dart';
import 'package:dreamloom/ui/screens/missions_sheet.dart';
import 'package:dreamloom/ui/screens/moon_tree_screen.dart';
import 'package:dreamloom/ui/screens/night_pass_sheet.dart';
import 'package:dreamloom/ui/screens/settings_sheet.dart';
import 'package:dreamloom/ui/screens/whats_next_sheet.dart';
import 'package:dreamloom/ui/survey/survey_sheet.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../islands/dunes_test_utils.dart';
import '../world/world_test_utils.dart' show capture, loadFonts;

/// The 1.6 quality bar for the town's own screens: every tab, sheet,
/// screen and dialog at 320, 360 and 411 dp and on a 10-inch tablet, at
/// text sizes 1.0, 1.3, 1.6 and 2.0, from top to bottom. Nothing
/// overflows, no text is cut, every button has a spoken label and room for
/// a finger. (The islands have the same test in test/islands/.)
/// CAPTURE_SCREENSHOTS=1 also writes a picture of each.
void main() {
  // A festival on an island, late in a game that has been everywhere.
  final e = GameEvents.edition(3);
  final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);

  GameState late() {
    final g = inDunes(dunesLate, there: false);
    final q = quietGame(now: now);
    return Engine.refreshMissions(
      q.copyWith(
        installMs: now
            .subtract(const Duration(days: 60))
            .millisecondsSinceEpoch,
        dreamlight: 4.56e27,
        totalEarned: 9.9e40,
        stars: 123456,
        shards: 9500,
        moonstones: 987654321,
        dawnCount: 57,
        skills: {for (final n in MoonTree.nodes) n.id},
        moonRanks: {'income': 12, 'dawn': 7},
        cards: {
          for (final (i, l) in Towns.allLooms.indexed)
            l.id: CardState(rarity: i % 4, level: 5 + i % 9, copies: i * 7),
        },
        collection: {
          for (final (i, d) in Collections.allDreams.indexed)
            if (i.isEven) d.id,
        },
        companions: CompanionsState(
          levels: {
            for (final (i, c) in Companions.all.indexed)
              if (i.isEven) c.id: 1 + i % Companions.maxLevel,
          },
        ),
        looms: [
          for (var i = 0; i < 8; i++)
            LoomState(
              level: 1150 + i * 30,
              hasHelper: i.isEven,
              upgrades: i % 4,
            ),
        ],
        islands: g.islands,
        // Every pack on offer, the pass under way, the keepsake won.
        launch: LaunchState(
          pass: PassState(
            season: 2,
            startMs: now
                .subtract(const Duration(days: 9))
                .millisecondsSinceEpoch,
            points: 294,
            taken: {for (var i = 1; i < 12; i++) i},
          ),
          packUntil: {
            for (final id in IslandId.values)
              id: now.add(const Duration(hours: 40)).millisecondsSinceEpoch,
          },
          keepsake: true,
        ),
      ),
      now,
    );
  }

  void sheet(BuildContext c, Widget w) =>
      unawaited(showGameSheet<void>(c, (_) => w));

  final screens = <String, void Function(BuildContext)>{
    'journal': JournalSheet.open,
    'missions': (c) => sheet(c, const MissionsSheet()),
    'achievements': (c) => sheet(c, const AchievementsSheet()),
    'night-pass': NightPassSheet.open,
    'survey': (c) => unawaited(SurveySheet.open(c, 10)),
    'next': (c) => sheet(c, const WhatsNextSheet()),
    'collections': (c) => sheet(c, const CollectionsSheet()),
    'cards': (c) => sheet(c, const CardsSheet()),
    'companions': (c) => sheet(c, const CompanionNookSheet()),
    'minigames': (c) => sheet(c, const MinigamesSheet()),
    'friends': (c) => sheet(c, const FriendsSheet()),
    'social': (c) {
      Social.on = true;
      addTearDown(() => Social.on = false);
      sheet(c, const SocialSheet());
    },
    for (final tab in [SocialTab.league, SocialTab.clan, SocialTab.chat])
      'social ${tab.name}': (c) {
        Social.on = true;
        addTearDown(() => Social.on = false);
        sheet(c, SocialSheet(tab: tab));
      },
    'visit': (c) {
      Social.on = true;
      addTearDown(() => Social.on = false);
      unawaited(VisitScreen.open(c, PracticeSocial.dreamfolk()['df_oru']!));
    },
    'settings': (c) => sheet(c, const SettingsSheet()),
    'language': (c) => sheet(c, const LanguageSheet()),
    'goals': (c) => sheet(
      c,
      GoalsSheet(
        home:
            c.findAncestorWidgetOfExactType<WorldHome>()?.home ??
            HomeController(),
      ),
    ),
    'ask-luma': AskLumaSheet.open,
    'flow': FlowExplainer.open,
    'festival': EventScreen.open,
    'moon-tree': MoonTreeScreen.open,
    'ranks': (c) => sheet(c, const RankSheet()),
    'chest': (c) => unawaited(ChestDialog.open(c, now)),
    'notifications': (c) =>
        unawaited(showGameDialog<void>(c, (_) => const NudgeDialog())),
    'credits': (c) => unawaited(
      Navigator.of(c)
          .push(MaterialPageRoute<void>(builder: (_) => const CreditsScreen())),
    ),
    for (final r in [Resource.dreamlight, Resource.moonstones])
      'currency-${r.name}': (c) => ResourceSheet.open(c, r),
  };

  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  for (final (w, tall) in [
    (320.0, 570.0),
    (360.0, 640.0),
    (411.0, 890.0),
    (800.0, 1280.0),
  ]) {
    for (final scale in [1.0, 1.3, 1.6, 2.0]) {
      testWidgets('${w.toInt()} dp, text x$scale', (tester) async {
        await tester.runAsync(loadFonts);
        final wrong = <String>{};
        final h = AppHarness(
          social: PracticeSocial()..rules = true,
          save: late(),
          asIs: true,
        )..clock.set(now);
        await h.pump(tester, width: w, height: tall, textScale: scale);
        h.c.dismissChest();
        await h.settle(tester);

        Future<void> look(String at, {bool buttons = true}) async {
          final e = tester.takeException();
          if (e != null) wrong.add('$at: ${'$e'.split('\n').first}');
          for (final el in find.byType(RichText).hitTestable().evaluate()) {
            final p = el.renderObject;
            if (p is RenderParagraph && p.didExceedMaxLines) {
              wrong.add('$at: "${p.text.toPlainText()}" is cut');
            }
          }
          if (!buttons) return;
          for (final (g, what) in [
            (
              const MinimumTapTargetGuideline(size: Size(44, 44), link: ''),
              'small button',
            ),
            (labeledTapTargetGuideline, 'no label'),
          ]) {
            final r = await g.evaluate(tester);
            if (!r.passed) wrong.add('$at: $what: ${r.reason}');
          }
        }

        Future<void> down(String at) async {
          for (var i = 0; i < 8; i++) {
            final g = await tester.startGesture(Offset(w / 2, tall * 0.8));
            await g.moveBy(const Offset(0, -20));
            await g.moveBy(Offset(0, -tall * 0.4));
            await g.up();
            await h.settle(tester, frames: 3);
            await look('$at, further down', buttons: false);
          }
        }

        final size = '${w.toInt()}_x${(scale * 10).toInt()}';
        Future<void> shot(String name) =>
            capture(tester, const Key('screen'), 'all_${name}_$size');

        await look('town');
        await shot('town');
        for (final MapEntry(key: name, value: open) in screens.entries) {
          open(
            tester.element(
              find.byKey(const Key('world-home'), skipOffstage: false),
            ),
          );
          await h.settle(tester, frames: 20);
          await look(name);
          await shot(name);
          await down(name);
          Navigator.of(
            tester.element(
              find.byKey(const Key('world-home'), skipOffstage: false),
            ),
          ).popUntil((r) => r.isFirst);
          await h.settle(tester, frames: 20);
        }
        for (final tab in ['Upgrades', 'Keepers', 'Dawn', 'Shop']) {
          await h.openTab(tester, tab);
          await look(tab);
          await shot(tab.toLowerCase());
          await down(tab);
        }
        expect(wrong, isEmpty, reason: wrong.join('\n'));
      });
    }
  }
}
