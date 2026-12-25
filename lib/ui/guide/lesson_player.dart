import 'package:flutter/widgets.dart';

import 'guide_overlay.dart';
import 'luma_lessons.dart';

/// Runs a list of [GuideStep]s over [child], one after another.
///
/// The integrator keeps the "seen" set: call [onFinished] to persist the
/// lesson id. When the game itself sees the asked-for action happen (the
/// well was tapped through the cut-out, a keeper hired from a sheet), it
/// can also call [LessonPlayerState.next].
class LessonPlayer extends StatefulWidget {
  const LessonPlayer({
    super.key,
    required this.steps,
    required this.child,
    this.onFinished,
    this.onStep,
    this.onSettings,
    this.active = true,
  });

  final List<GuideStep> steps;
  final Widget child;

  /// Called once when the last step is done (`skipped` false) or Skip is
  /// pressed (`skipped` true).
  final void Function(bool skipped)? onFinished;

  /// Called when a step starts (for analytics or camera moves).
  final ValueChanged<int>? onStep;

  /// Shown as a Settings button beside Skip (Settings stays reachable
  /// while the screen is dimmed).
  final VoidCallback? onSettings;
  final bool active;

  @override
  State<LessonPlayer> createState() => LessonPlayerState();
}

class LessonPlayerState extends State<LessonPlayer> {
  int _index = 0;
  bool _done = false;

  int get index => _index;
  bool get done => _done;
  GuideStep? get current =>
      !_done && widget.active && _index < widget.steps.length
      ? widget.steps[_index]
      : null;

  @override
  void initState() {
    super.initState();
    if (widget.steps.isEmpty) _done = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_done) widget.onStep?.call(0);
    });
  }

  @override
  void didUpdateWidget(LessonPlayer oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (!identical(old.steps, widget.steps)) {
      _index = 0;
      _done = widget.steps.isEmpty;
    }
  }

  /// Ends the current step and starts the next (or finishes).
  void next() {
    if (_done) return;
    if (_index + 1 >= widget.steps.length) {
      setState(() => _done = true);
      widget.onFinished?.call(false);
      return;
    }
    setState(() => _index++);
    widget.onStep?.call(_index);
  }

  void skip() {
    if (_done) return;
    setState(() => _done = true);
    widget.onFinished?.call(true);
  }

  @override
  Widget build(BuildContext context) {
    return GuideOverlay(
      step: current,
      onStepDone: next,
      onSkip: skip,
      onSettings: widget.onSettings,
      child: widget.child,
    );
  }
}

/// Turns a [Lesson] into steps: its lines pointed at [target], and, if
/// the lesson asks the player to do something, a wait for the target tap.
/// Lines beyond three are never authored (the data test checks).
List<GuideStep> lessonSteps(
  Lesson lesson,
  GuideTargetResolver target, {
  bool allowTapThrough = true,
  bool short = false,
}) => [
  GuideStep(
    id: lesson.id,
    targetResolver: target,
    lines: short ? lesson.lines.take(1).toList() : lesson.lines,
    allowTapThrough: allowTapThrough,
    doIt: lesson.doIt,
  ),
];

/// The lesson for an id, or null (an engine id with no lesson yet).
Lesson? lessonFor(String id) => lessons[id];
