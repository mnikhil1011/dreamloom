import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../companions/companion_nook.dart';
import '../minigames/minigame_session.dart';
import '../minigames/minigames_sheet.dart';

/// The town's way into a minigame: [id] is a minigame id
/// ('nightmare_run' at the Lantern Watchtower, 'bottle' at the Nightmare
/// Lab), or null for the whole list.
Future<void> openTownMinigame(
  BuildContext context,
  WidgetRef ref, [
  String? id,
]) => showMinigamesSheet(
  context,
  ref,
  focus: MinigameKind.values.where((k) => k.id == id).firstOrNull,
);

/// The town's way into the Companion Nook.
Future<void> openTownNook(BuildContext context, WidgetRef ref) =>
    showCompanionNook(context, ref);
