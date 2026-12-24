import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// QA (1.7 preview): a blend mode on the cap's picture drew a thin line
/// around it on phones with Impeller. A matrix leaves empty pixels empty.
void main() {
  testWidgets('nightcaps are tinted with a matrix, never blended', (
    tester,
  ) async {
    Future<List<ColorFilter?>> filters(HelperPortrait p) async {
      await tester.pumpWidget(MaterialApp(home: Center(child: p)));
      expect(
        find.descendant(
          of: find.byType(HelperPortrait),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      return [
        for (final b in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(HelperPortrait),
            matching: find.byType(DecoratedBox),
          ),
        ))
          (b.decoration as BoxDecoration).image!.colorFilter,
      ];
    }

    const pink = HelperPortrait(color: Color(0xFFFF0080));
    expect(await filters(pink), [
      null,
      null,
      const ColorFilter.matrix([
        ...[1, 0, 0, 0, 0],
        ...[0, 0, 0, 0, 0],
        ...[0, 0, 128 / 255, 0, 0],
        ...[0, 0, 0, 1, 0],
      ]),
    ]);
    final shape = await filters(
      const HelperPortrait(color: Color(0xFFFF0080), silhouette: true),
    );
    expect(shape.toSet(), hasLength(1));
    expect(shape.first, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
