import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../config/balance.dart';
import 'common.dart';
import 'txt.dart';

/// "Watch a short ad, get this": the quiet outlined button of an event's
/// extra. Its ad is asked for ahead of time; with Remove ads it has no film
/// sign and gives at once.
class AdGiftButton extends ConsumerStatefulWidget {
  const AdGiftButton({
    super.key,
    required this.id,
    required this.free,
    required this.label,
    required this.kind,
    required this.onTap,
  });

  final String id;
  final bool free;
  final String label;
  final AdPlacement kind;
  final Future<void> Function() onTap;

  @override
  ConsumerState<AdGiftButton> createState() => _AdGiftButtonState();
}

class _AdGiftButtonState extends ConsumerState<AdGiftButton> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).warmAd(widget.kind);
    });
  }

  @override
  Widget build(BuildContext context) => PopButton(
    key: Key(widget.id),
    minWidth: 220,
    maxWidth: 340,
    outline: true,
    onPressed: () => unawaited(widget.onTap()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.free) ...[
          const Icon(Icons.play_circle_fill_rounded, size: 20),
          const SizedBox(width: 6),
        ],
        Flexible(child: Txt(widget.label, textAlign: TextAlign.center)),
      ],
    ),
  );
}
