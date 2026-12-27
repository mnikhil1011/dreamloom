import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA: tap targets (size and overlap) on every tab, and layouts the main
/// layout test doesn't cover: 320 dp phones, landscape and a 10" tablet.
void main() {
  GameState midGame() {
    final g = quietGame(dreamlight: 4.56e12).copyWith(
      stars: 345,
      moonstones: 20,
      dawnCount: 2,
      looms: [
        for (var i = 0; i < 8; i++)
          LoomState(level: 40 + i * 10, hasHelper: i < 5),
      ],
    );
    return Engine.addBoost(g, appStart, 1);
  }

  /// Tappable semantics nodes with their global rects.
  List<(String, Rect)> tappables(WidgetTester tester) {
    final out = <(String, Rect)>[];
    void visit(SemanticsNode n, Matrix4 parent) {
      final m = parent.clone();
      if (n.transform != null) m.multiply(n.transform!);
      final d = n.getSemanticsData();
      if (!n.isInvisible &&
          !n.isMergedIntoParent &&
          d.hasAction(SemanticsAction.tap)) {
        out.add((
          (d.label.isEmpty ? d.tooltip : d.label).replaceAll('\n', ' '),
          MatrixUtils.transformRect(m, n.rect),
        ));
      }
      n.visitChildren((c) {
        visit(c, m);
        return true;
      });
    }

    var root = tester.getSemantics(find.byKey(const Key('screen')));
    while (root.parent != null) {
      root = root.parent!;
    }
    visit(root, Matrix4.identity());
    return out;
  }

  const screen = Rect.fromLTWH(0, 0, 411, 860);

  for (final tab in ['Town', 'Build', 'Upgrades', 'Helpers', 'Shop']) {
    testWidgets('tap targets on $tab: at least 48 dp, none overlapping', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = AppHarness(save: midGame());
      await h.pump(tester);
      if (tab != 'Town') await h.openTab(tester, tab);
      await h.settle(tester, frames: 4);
      final all = tappables(tester);
      // Device pixels: the harness uses devicePixelRatio 3.
      final scale = all.isEmpty
          ? 1.0
          : (all.map((n) => n.$2.right).reduce((a, b) => a > b ? a : b) > 500
                ? 3.0
                : 1.0);
      final nodes = [
        for (final (l, r) in all)
          if (r.height > 1)
            (
              l,
              Rect.fromLTRB(
                r.left / scale,
                r.top / scale,
                r.right / scale,
                r.bottom / scale,
              ),
            ),
      ];
      expect(nodes, isNotEmpty);
      // Lists clip what is half scrolled out at their edges.
      final edges = [
        for (final e in find.byType(Scrollable).evaluate())
          if (e.renderObject case final RenderBox b when b.hasSize)
            MatrixUtils.transformRect(
              b.getTransformTo(null),
              Offset.zero & b.size,
            ),
      ];
      bool clipped(Rect r) => edges.any(
        (v) => (r.bottom - v.bottom).abs() < 1 || (r.top - v.top).abs() < 1,
      );
      final problems = <String>[];
      for (final (label, r) in nodes) {
        if (r.intersect(screen) != r) continue; // partly scrolled away
        if (clipped(r)) continue;
        // Full-width rows clipped by the list's edge are big enough.
        if (r.width >= 300) continue;
        if (r.width < 47.5 || r.height < 47.5) {
          problems.add(
            'small: "$label" ${r.width.round()}x${r.height.round()}',
          );
        }
      }
      for (var i = 0; i < nodes.length; i++) {
        for (var j = i + 1; j < nodes.length; j++) {
          final a = nodes[i].$2, b = nodes[j].$2;
          if (a.intersect(screen) != a || b.intersect(screen) != b) continue;
          // On the list tabs a row scrolled past the list's end keeps its
          // full rect, but the nav bar's own space starts there.
          if (tab != 'Town' &&
              nodes[i].$1.contains('Tab ') != nodes[j].$1.contains('Tab ')) {
            continue;
          }
          // A tile's map button sits whole inside its corner; the tile
          // around it stays far bigger than a finger.
          final map =
              nodes[i].$1 == 'Show on map' || nodes[j].$1 == 'Show on map';
          final (inner, outer) = a.width * a.height < b.width * b.height
              ? (a, b)
              : (b, a);
          if (map &&
              outer.overlaps(inner) &&
              outer.width >= 120 &&
              outer.width * outer.height > 2 * inner.width * inner.height) {
            continue;
          }
          final o = a.intersect(b);
          if (o.width > 4 && o.height > 4) {
            problems.add(
              'overlap: "${nodes[i].$1}" and "${nodes[j].$1}" '
              '(${o.width.round()}x${o.height.round()})',
            );
          }
        }
      }
      if (problems.isNotEmpty) {
        // ignore: avoid_print
        print('$tab:\n  ${problems.join('\n  ')}');
      }
      expect(problems, isEmpty);
      handle.dispose();
    });
  }

  for (final (name, w, hgt) in [
    ('320 dp phone', 320.0, 568.0),
    ('landscape phone', 860.0, 411.0),
    ('10 inch tablet', 800.0, 1280.0),
  ]) {
    testWidgets('every tab fits on a $name', (tester) async {
      final h = AppHarness(save: midGame());
      await h.pump(tester, width: w, height: hgt);
      expect(tester.takeException(), isNull, reason: 'Town');
      for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop', 'Town']) {
        await h.openTab(tester, tab);
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) {
          await tester.drag(list.first, const Offset(0, -3000));
          await h.settle(tester, frames: 2);
        }
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }
}
