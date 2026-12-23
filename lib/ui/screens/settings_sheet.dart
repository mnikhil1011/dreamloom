import '../home/ask_luma.dart';
import '../home/chip_dismissals.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/links.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../widgets/cloud_save_tile.dart';
import '../widgets/common.dart';
import 'credits_screen.dart';
import 'dialogs.dart';
import '../widgets/ui_zoom.dart';

/// Whether the game ships music: the 1.3 lullaby (MusicService). Music
/// and Sound are separate switches; ambience follows Sound.
const bool hasMusic = true;

class SettingsSheet extends ConsumerStatefulWidget {
  const SettingsSheet({super.key});

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final st = g.settings;
    final now = c.now;
    Widget toggle(String key, String label, bool value, ValueChanged<bool> f) =>
        SwitchListTile(
          key: Key(key),
          contentPadding: EdgeInsets.zero,
          title: Text(label, style: baloo(15)),
          value: value,
          onChanged: f,
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Settings'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              toggle(
                'set-sound',
                'Sound',
                st.sound,
                (v) => c.updateSettings((s) => s.copyWith(sound: v)),
              ),
              // Saved in Settings.music; the controller passes it to the
              // MusicService (see lib/services/music_service.dart).
              if (hasMusic)
                toggle(
                  'set-music',
                  'Music',
                  st.music,
                  (v) => c.updateSettings((s) => s.copyWith(music: v)),
                ),
              toggle(
                'set-haptics',
                'Vibration',
                st.haptics,
                (v) => c.updateSettings((s) => s.copyWith(haptics: v)),
              ),
              toggle(
                'set-scientific',
                'Scientific numbers (1.23e15)',
                st.scientific,
                (v) => c.updateSettings((s) => s.copyWith(scientific: v)),
              ),
              toggle(
                'set-goal-chips',
                'Show goal chips on the map',
                st.goalChips,
                (v) => c.updateSettings((s) => s.copyWith(goalChips: v)),
              ),
              toggle(
                'set-town-news',
                'Town news',
                !st.closedChips.containsKey(ChipDismissals.news),
                (v) => ref.read(chipDismissalsProvider.notifier).showNews(v),
              ),
              const CloudSaveTile(),
              const Divider(),
              ListTile(
                key: const Key('open-ask-luma'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Palette.moonGold,
                ),
                title: Text('Ask Luma', style: baloo(15)),
                subtitle: Text(
                  'Hear her lessons again',
                  style: baloo(12, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => AskLumaSheet.open(context),
              ),
              if (c.privacyOptionsRequired)
                ListTile(
                  key: const Key('privacy-choices'),
                  contentPadding: EdgeInsets.zero,
                  title: Text('Privacy choices', style: baloo(15)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: c.showPrivacyOptions,
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Privacy policy', style: baloo(15)),
                subtitle: Text(
                  Links.privacyPolicy,
                  style: baloo(11, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: () => Links.open(Links.privacyPolicy),
              ),
              ListTile(
                key: const Key('credits'),
                contentPadding: EdgeInsets.zero,
                title: Text('Credits', style: baloo(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const UiZoom(child: CreditsScreen()),
                  ),
                ),
              ),
              if (Engine.canEnterInviteCode(g, now)) ...[
                const Divider(),
                Text('Got an invite code?', style: baloo(15, weight: 700)),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('invite-field'),
                        controller: _code,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'DREAM-XXXX',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopButton(
                      key: const Key('invite-apply'),
                      minWidth: 64,
                      onPressed: () {
                        c.enterInviteCode(_code.text);
                        FocusScope.of(context).unfocus();
                      },
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ],
              const Divider(),
              ListTile(
                key: const Key('delete-save'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Delete save',
                  style: baloo(15, color: Palette.danger),
                ),
                onTap: () => confirmDeleteSave(context, ref),
              ),
              const SizedBox(height: 8),
              Text(
                'Dreamloom ${Links.version}',
                textAlign: TextAlign.center,
                style: baloo(12, color: Palette.textDim),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
