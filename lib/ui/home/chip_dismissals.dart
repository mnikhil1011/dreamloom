import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Map chips and banners the player closed this session (1.4), each with
/// the content it showed then. A closed chip stays folded into the goals
/// button until its content changes (a new unlock, a new wish), then it
/// comes back on its own.
class ChipDismissals extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  /// Closes chip [id] while it shows [content].
  void dismiss(String id, String content) => state = {...state, id: content};

  /// Brings every closed chip back (the goals sheet's "Show all").
  void restoreAll() => state = const {};

  /// Brings chip [id] back.
  void restore(String id) => state = {...state}..remove(id);

  /// Whether chip [id] showing [content] stays folded away.
  bool hidden(String id, String content) => state[id] == content;
}

final chipDismissalsProvider =
    NotifierProvider<ChipDismissals, Map<String, String>>(ChipDismissals.new);
