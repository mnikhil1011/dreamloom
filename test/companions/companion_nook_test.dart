import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/companions/active_companion_overlay.dart';
import 'package:dreamloom/ui/companions/companion_info.dart';
import 'package:dreamloom/ui/companions/companion_nook.dart';
import 'package:dreamloom/ui/companions/hatch_animation.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fixtures.dart';
import '../minigames/mini_harness.dart';

int _ms(DateTime t) => t.millisecondsSinceEpoch;

GameState nook({
  Map<String, int> levels = const {},
  List<String> active = const [],
  List<int> eggs = const [],
  double essence = 0,
  bool secondSlot = false,
}) {
  final g = edgeGame();
  return g.copyWith(
    skills: secondSlot ? {...g.skills, 'help_kin'} : g.skills,
    companions: g.companions.copyWith(
      levels: levels,
      active: active,
      nook: eggs,
      essence: essence,
    ),
  );
}

/// Scrolls a sheet's list until [key] can be tapped.
Future<void> reach(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      80,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  Future<MiniHarness> openNook(WidgetTester tester, GameState g) async {
    final h = MiniHarness(g);
    addTearDown(h.dispose);
    await h.pump(tester, Opener((c, r) => showCompanionNook(c, r)));
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester);
    return h;
  }

  Future<MiniHarness> openDetail(
    WidgetTester tester,
    GameState g,
    String id,
  ) async {
    final h = MiniHarness(g);
    addTearDown(h.dispose);
    await h.pump(
      tester,
      Opener(
        (c, _) => showGameSheet<void>(
          c,
          (_) => CompanionDetailSheet(id: id, animate: false),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester);
    return h;
  }

  group('Companion Nook', () {
    testWidgets('all nine, unmet ones as silhouettes in family colours', (
      tester,
    ) async {
      await openNook(tester, nook(levels: {'boo_hum': 2}, essence: 17));
      expect(find.text('Companion Nook'), findsOneWidget);
      expect(find.textContaining('17  nightmare essence'), findsOneWidget);
      expect(find.text('1 of 9 met'), findsOneWidget);
      await reach(tester, 'companion-boo_hum');
      expect(find.text('Boo-Hum'), findsWidgets);
      expect(find.text('???'), findsWidgets);
      for (final c in Companions.all) {
        await tester.scrollUntilVisible(
          find.byKey(Key('companion-${c.id}')),
          150,
          scrollable: find.descendant(
            of: find.byKey(const Key('nook-list')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      expect(find.text('Guardians'), findsOneWidget);
      expect(find.textContaining('optional'), findsOneWidget);
      expect(
        familyColor(CompanionFamily.ghost),
        isNot(familyColor(CompanionFamily.pet)),
      );
    });

    testWidgets('nothing to wake: the button is off and says how', (
      tester,
    ) async {
      await openNook(tester, nook());
      final b = tester.widget<FilledButton>(
        find.byKey(const Key('nook-hatch')),
      );
      expect(b.onPressed, isNull);
      expect(
        find.textContaining('Bottle the Nightmare at silver'),
        findsOneWidget,
      );
    });

    testWidgets('a sleeping egg counts down; once awake it hatches', (
      tester,
    ) async {
      final wake = t0.add(const Duration(hours: 2));
      final h = await openNook(tester, nook(eggs: [_ms(wake)]));
      expect(find.text('2h 00m'), findsOneWidget);
      h.clock.set(wake);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Ready!'), findsOneWidget);
      await tester.tap(find.byKey(const Key('nook-hatch')));
      await tester.pump();
      // The egg shakes, cracks, bursts, and the companion is revealed.
      expect(find.byKey(const Key('hatch-overlay')), findsOneWidget);
      final next = tester.widget<FilledButton>(
        find.byKey(const Key('hatch-next')),
      );
      expect(next.onPressed, isNull, reason: 'not before the reveal');
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 2000));
      await frames(tester, n: 4);
      final woke = h.game.companions.levels.keys.single;
      final def = Companions.byId[woke]!;
      expect(find.text('Welcome, ${def.name}!'), findsOneWidget);
      // The first companion walks with you straight away.
      expect(h.game.companions.active, [woke]);
      expect(h.game.companions.nook, isEmpty);
      await tester.tap(find.byKey(const Key('hatch-next')));
      await frames(tester, n: 8);
      expect(find.byKey(const Key('hatch-overlay')), findsNothing);
      expect(find.text('1 of 9 met'), findsOneWidget);
    });

    testWidgets('the reveal steps through every egg, repeats marked', (
      tester,
    ) async {
      final g = nook(levels: {'boo_hum': 1});
      final h = MiniHarness(g);
      addTearDown(h.dispose);
      await h.pump(
        tester,
        Opener(
          (c, _) => showHatchReveal(
            c,
            HatchResult(
              g.copyWith(
                companions: g.companions.copyWith(
                  levels: {'boo_hum': 2, 'starwing': 1},
                ),
              ),
              const ['starwing', 'boo_hum'],
              duplicates: 1,
            ),
            ownedBefore: {'boo_hum'},
          ),
        ),
        reduceMotion: true,
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await frames(tester, n: 4);
      expect(find.text('Welcome, Starwing!'), findsOneWidget);
      expect(find.text('Next egg'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hatch-next')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await frames(tester, n: 4);
      expect(find.text('Another Boo-Hum!'), findsOneWidget);
      expect(find.textContaining('a level up'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hatch-next')));
      await frames(tester, n: 6);
      expect(find.byKey(const Key('hatch-overlay')), findsNothing);
    });

    testWidgets('reduced motion: the egg does not shake', (tester) async {
      final h = MiniHarness(nook());
      addTearDown(h.dispose);
      await h.pump(
        tester,
        HatchEgg(companionId: 'puddlemoth', footer: (_) => const SizedBox()),
        reduceMotion: true,
      );
      final s = tester.state<HatchEggState>(find.byType(HatchEgg));
      expect(s.reduce, isTrue);
      expect(s.c.duration, const Duration(milliseconds: 4200));
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('slots: the active one shows; slot 2 is locked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openNook(tester, nook(levels: {'boo_hum': 2}, active: ['boo_hum']));
      expect(find.bySemanticsLabel('Slot 1, Boo-Hum'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Slot 2 locked')), findsOneWidget);
      handle.dispose();
    });
  });

  group('companion detail', () {
    testWidgets('shows family, a funny line, its effect and level', (
      tester,
    ) async {
      await openDetail(tester, nook(levels: {'halo_drift': 2}), 'halo_drift');
      expect(find.text('Halo Drift'), findsOneWidget);
      expect(find.text('Guardian'), findsOneWidget);
      expect(find.text(companionFlavour['halo_drift']!), findsOneWidget);
      expect(find.text('Level 2 of 5'), findsOneWidget);
      expect(find.text('+6% dreams'), findsOneWidget);
      expect(find.text('+20% nightmare essence'), findsOneWidget);
      expect(find.textContaining('At level 3: +9% dreams'), findsOneWidget);
    });

    testWidgets('set active in slot 1', (tester) async {
      final h = await openDetail(
        tester,
        nook(levels: {'boo_hum': 1, 'sheetling': 1}, active: ['boo_hum']),
        'sheetling',
      );
      await reach(tester, 'companion-slot-1');
      expect(find.text('Slot 1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('companion-slot-1')));
      await frames(tester, n: 2);
      expect(h.game.companions.active, ['sheetling']);
      expect(find.text('In slot 1'), findsOneWidget);
    });

    testWidgets('a swap can be undone for five seconds', (tester) async {
      Future<MiniHarness> swap() async {
        final h = await openDetail(
          tester,
          nook(levels: {'boo_hum': 1, 'sheetling': 1}, active: ['boo_hum']),
          'sheetling',
        );
        await reach(tester, 'companion-slot-1');
        await tester.tap(find.byKey(const Key('companion-slot-1')));
        await frames(tester, n: 2);
        expect(h.game.companions.active, ['sheetling']);
        return h;
      }

      final h = await swap();
      await reach(tester, 'companion-undo');
      await tester.tap(find.byKey(const Key('companion-undo')));
      await frames(tester, n: 2);
      expect(h.game.companions.active, ['boo_hum']);
      expect(find.byKey(const Key('companion-undo')), findsNothing);
      await tester.tap(find.byKey(const Key('companion-slot-1')));
      await frames(tester, n: 2);
      await tester.pump(const Duration(seconds: 5));
      await frames(tester, n: 2);
      expect(find.byKey(const Key('companion-undo')), findsNothing);
      expect(h.game.companions.active, ['sheetling']);
    });

    testWidgets('slot 2 is locked without the Moon Tree node', (tester) async {
      final h = await openDetail(
        tester,
        nook(levels: {'boo_hum': 1, 'sheetling': 1}, active: ['boo_hum']),
        'sheetling',
      );
      await reach(tester, 'companion-slot-2');
      final b = tester.widget<OutlinedButton>(
        find.byKey(const Key('companion-slot-2')),
      );
      expect(b.onPressed, isNull);
      expect(find.text('Slot 2 locked'), findsOneWidget);
      await reach(tester, 'companion-slot2-hint');
      expect(find.byKey(const Key('companion-slot2-hint')), findsOneWidget);
      expect(find.textContaining('Kindred spirits'), findsWidgets);
      await tester.tap(
        find.byKey(const Key('companion-slot-2')),
        warnIfMissed: false,
      );
      expect(h.game.companions.active, ['boo_hum']);
    });

    testWidgets('with the second slot, both walk with you', (tester) async {
      final h = await openDetail(
        tester,
        nook(
          levels: {'boo_hum': 1, 'sheetling': 1},
          active: ['boo_hum'],
          secondSlot: true,
        ),
        'sheetling',
      );
      expect(find.byKey(const Key('companion-slot2-hint')), findsNothing);
      await reach(tester, 'companion-slot-2');
      await tester.tap(find.byKey(const Key('companion-slot-2')));
      await frames(tester, n: 2);
      expect(h.game.companions.active, ['boo_hum', 'sheetling']);
    });

    testWidgets('feeding a ghost costs essence and raises its level', (
      tester,
    ) async {
      final h = await openDetail(
        tester,
        nook(levels: {'boo_hum': 1}, essence: 10),
        'boo_hum',
      );
      expect(find.textContaining('Feed  6 essence'), findsOneWidget);
      await tester.tap(find.byKey(const Key('companion-feed')));
      await frames(tester, n: 2);
      expect(h.game.companions.levelOf('boo_hum'), 2);
      expect(h.game.companions.essence, 4);
      expect(find.text('Level 2 of 5'), findsOneWidget);
      // 12 essence now, with 4 left: the button turns off and says why.
      final b = tester.widget<FilledButton>(
        find.byKey(const Key('companion-feed')),
      );
      expect(b.onPressed, isNull);
      expect(
        find.textContaining('Ghosts eat nightmare essence'),
        findsOneWidget,
      );
    });

    testWidgets('an unmet companion is a silhouette with a hint', (
      tester,
    ) async {
      await openDetail(tester, nook(), 'starwing');
      expect(find.text('Not met yet'), findsOneWidget);
      expect(find.text('Starwing'), findsNothing);
      expect(find.byKey(const Key('companion-feed')), findsNothing);
      expect(find.textContaining('tamed nightmare might wake'), findsOneWidget);
    });

    testWidgets('accessibility: tap targets and labels', (tester) async {
      final handle = tester.ensureSemantics();
      await openDetail(tester, nook(levels: {'boo_hum': 1}), 'boo_hum');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('ActiveCompanionOverlay', () {
    Future<MiniHarness> overlay(WidgetTester tester, GameState g) async {
      final h = MiniHarness(g);
      addTearDown(h.dispose);
      await h.pump(
        tester,
        const Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: ActiveCompanionOverlay(animate: false)),
            ],
          ),
        ),
      );
      return h;
    }

    testWidgets('nothing without an active companion', (tester) async {
      await overlay(tester, nook(levels: {'boo_hum': 1}));
      expect(find.byKey(const Key('active-companion')), findsNothing);
    });

    testWidgets('floats the active companion; a tap opens the Nook', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await overlay(
        tester,
        nook(levels: {'boo_hum': 1}, active: ['boo_hum']),
      );
      expect(find.byKey(const Key('active-companion')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Boo-Hum is with you')),
        findsOneWidget,
      );
      // Bottom-left corner.
      final at = tester.getCenter(find.byKey(const Key('active-companion')));
      expect(at.dx, lessThan(150));
      expect(at.dy, greaterThan(500));
      // A new companion set active shows at once.
      h.c.debugSetGame(
        nook(
          levels: {'boo_hum': 1, 'starwing': 1},
          active: ['starwing', 'boo_hum'],
          secondSlot: true,
        ),
      );
      await frames(tester, n: 2);
      expect(
        find.bySemanticsLabel(RegExp('Starwing and Boo-Hum are with you')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('active-companion')));
      await frames(tester);
      expect(find.text('Companion Nook'), findsOneWidget);
      handle.dispose();
    });
  });
}
