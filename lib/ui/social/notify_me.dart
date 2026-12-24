import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../widgets/txt.dart';

/// Switches notifications on, where they are wanted; gone once they are.
class NotifyMe extends ConsumerWidget {
  const NotifyMe(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final on = ref.watch(
      gameProvider.select((m) => m.game?.settings.notifyFriends ?? true),
    );
    if (on || !c.canNotify) return const SizedBox.shrink();
    return TextButton.icon(
      key: const Key('notify-me'),
      onPressed: () => c.setNotify(true),
      icon: const Icon(Icons.notifications_rounded),
      label: Txt(words),
    );
  }
}
