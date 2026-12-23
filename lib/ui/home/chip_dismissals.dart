import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';

/// Map chips and banners the player closed (1.4), each with the content it
/// showed then. A closed chip stays folded into the goals button until its
/// content changes (a new unlock, a new wish), then it comes back on its
/// own. Saved with the settings, so a restart doesn't bring them back.
class ChipDismissals extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => ref.watch(
    gameProvider.select((m) => m.game?.settings.closedChips ?? const {}),
  );

  void _save(Map<String, String> closed) => ref
      .read(gameProvider.notifier)
      .updateSettings((s) => s.copyWith(closedChips: Map.unmodifiable(closed)));

  /// Closes chip [id] while it shows [content].
  void dismiss(String id, String content) => _save({...state, id: content});

  /// Brings every closed chip back (the goals sheet's "Show all"). The
  /// town news is not a goal: Settings, "Town news", brings it back.
  void restoreAll() => _save({news: ?state[news], seenNews: ?state[seenNews]});

  /// The town-news line. Its headline changes every few hours, so unlike
  /// a goal chip it stays closed until the player turns it on again.
  static const String news = 'murmur';

  bool get newsOff => state.containsKey(news);

  void showNews(bool on) => on
      ? _save(
          {...state}
            ..remove(news)
            ..remove(seenNews),
        )
      : dismiss(news, 'off');

  /// The headline that had its few seconds on the map; it now waits in the
  /// goals sheet, also after a restart, until there is a new one.
  static const String seenNews = 'murmur-seen';

  /// Brings chip [id] back.
  void restore(String id) => _save({...state}..remove(id));

  /// Whether chip [id] showing [content] stays folded away.
  bool hidden(String id, String content) => state[id] == content;
}

final chipDismissalsProvider =
    NotifierProvider<ChipDismissals, Map<String, String>>(ChipDismissals.new);
