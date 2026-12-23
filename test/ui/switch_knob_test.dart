import 'dart:math' as math;

import 'package:dreamloom/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// QA (1.5 on the Android 8 emulator): a switch that is on showed a plain
/// gold blob: its knob was the same gold as the track.
void main() {
  testWidgets('the knob of a switch that is on stands out', (tester) async {
    late ThemeData theme;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Builder(
          builder: (context) {
            theme = Theme.of(context);
            return Scaffold(body: Switch(value: true, onChanged: (_) {}));
          },
        ),
      ),
    );
    const on = {WidgetState.selected};
    final knob =
        theme.switchTheme.thumbColor?.resolve(on) ??
        theme.colorScheme.onPrimary;
    final track =
        theme.switchTheme.trackColor?.resolve(on) ?? theme.colorScheme.primary;
    final a = knob.computeLuminance(), b = track.computeLuminance();
    final contrast = (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
    // WCAG's minimum for the parts of a control.
    expect(contrast, greaterThanOrEqualTo(3));
  });
}
