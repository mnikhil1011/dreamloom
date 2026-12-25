import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';

/// Luma's hints the player closed (1.4), each with what it said then: it
/// stays closed until it has something new to say. Saved with the
/// settings, so a restart doesn't bring them back.
class ChipDismissals extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => ref.watch(
    gameProvider.select((m) => m.game?.settings.closedChips ?? const {}),
  );

  /// Closes [id] while it shows [content].
  void dismiss(String id, String content) => ref
      .read(gameProvider.notifier)
      .updateSettings(
        (s) =>
            s.copyWith(closedChips: Map.unmodifiable({...state, id: content})),
      );
}

final chipDismissalsProvider =
    NotifierProvider<ChipDismissals, Map<String, String>>(ChipDismissals.new);
