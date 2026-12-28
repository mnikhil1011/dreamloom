import '../widgets/calm_route.dart';
import '../home/ask_luma.dart';
import '../guide/game_guide.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/links.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/cloud_save_tile.dart';
import '../social/safety.dart';
import '../widgets/common.dart';
import 'credits_screen.dart';
import 'dialogs.dart';
import '../widgets/ui_zoom.dart';
import '../../ui/widgets/txt.dart';
import '../../config/social.dart';
import '../../config/test_tools.dart';
import '../testers/tester_sheet.dart';
import '../../core/i18n.dart';

/// Whether the game ships music: the 1.3 lullaby (MusicService). Music
/// and Sound are separate switches; ambience follows Sound.
const bool hasMusic = true;

/// Picks the game's language: the phone's, or one of the game's own.
class LanguageSheet extends ConsumerWidget {
  const LanguageSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(
      gameProvider.select((m) => m.game!.settings.language),
    );
    final c = ref.read(gameProvider.notifier);
    return Column(
      key: const Key('language-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Language'),
        for (final (code, name) in [
          ('', 'Same as the phone'),
          for (final l in I18n.languages.entries) (l.key, l.value),
        ])
          ListTile(
            key: Key('language-$code'),
            contentPadding: EdgeInsets.zero,
            selected: now == code,
            leading: Icon(
              now == code
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
            ),
            title: Txt(name, style: baloo(15)),
            onTap: () {
              c.updateSettings((s) => s.copyWith(language: code));
              Navigator.of(context).pop();
            },
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6, right: 8),
          child: Txt(
            'More languages are on the way.',
            style: baloo(14, color: Palette.textDim),
          ),
        ),
      ],
    );
  }
}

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
    // Only what it shows: watching the whole game rebuilt the sheet on each
    // tick, and its sliders told the screen reader every time.
    final st = ref.watch(gameProvider.select((m) => m.game!.settings));
    final c = ref.read(gameProvider.notifier);
    final canEnterCode = ref.watch(
      gameProvider.select((m) => Engine.canEnterInviteCode(m.game!, c.now)),
    );
    Widget toggle(String key, String label, bool value, ValueChanged<bool> f) =>
        SwitchListTile(
          key: Key(key),
          contentPadding: EdgeInsets.zero,
          title: Txt(label, style: baloo(15)),
          value: value,
          onChanged: f,
        );
    Widget slider(
      String key,
      String label,
      bool on,
      double value,
      Settings Function(Settings, double) set,
    ) => Row(
      children: [
        SizedBox(width: 110, child: Txt(label, style: baloo(14))),
        Expanded(
          child: Slider(
            key: Key(key),
            value: value.clamp(0.0, 1.0),
            divisions: 20,
            label: '${(value * 100).round()}%',
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()}%',
            // Heard while dragging, saved once on release.
            onChanged: on
                ? (v) => c.updateSettings((s) => set(s, v), save: false)
                : null,
            onChangeEnd: (v) => c.updateSettings((s) => set(s, v)),
          ),
        ),
      ],
    );
    Widget head(String text) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Txt(text, style: baloo(16, weight: 800, color: Palette.moonGold)),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Settings'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              head('Sound'),
              toggle(
                'set-sound',
                'Sound',
                st.sound,
                (v) => c.updateSettings((s) => s.copyWith(sound: v)),
              ),
              slider(
                'set-sound-volume',
                'Sound volume',
                st.sound,
                st.soundVolume,
                (s, v) => s.copyWith(soundVolume: v),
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
              slider(
                'set-music-volume',
                'Music volume',
                st.music,
                st.musicVolume,
                (s, v) => s.copyWith(musicVolume: v),
              ),
              toggle(
                'set-haptics',
                'Vibration',
                st.haptics,
                (v) => c.updateSettings((s) => s.copyWith(haptics: v)),
              ),
              toggle(
                'set-left',
                'Buttons for the left hand',
                st.leftHand,
                (v) => c.updateSettings((s) => s.copyWith(leftHand: v)),
              ),
              if (c.nudgesSupported) ...[
                head('Notifications'),
                toggle(
                  'set-nudge-storage',
                  'The night jar is full',
                  st.notifyStorage,
                  (v) => c.setNudges((s) => s.copyWith(notifyStorage: v)),
                ),
                toggle(
                  'set-nudge-town',
                  'A building is finished',
                  st.notifyTown,
                  (v) => c.setNudges((s) => s.copyWith(notifyTown: v)),
                ),
                toggle(
                  'set-nudge-islands',
                  'News from the islands',
                  st.notifyIslands,
                  (v) => c.setNudges((s) => s.copyWith(notifyIslands: v)),
                ),
                toggle(
                  'set-nudge-chest',
                  'A new daily chest',
                  st.notifyChest,
                  (v) => c.setNudges((s) => s.copyWith(notifyChest: v)),
                ),
                toggle(
                  'set-nudge-tries',
                  'A game try is ready',
                  st.notifyTries,
                  (v) => c.setNudges((s) => s.copyWith(notifyTries: v)),
                ),
                toggle(
                  'set-nudge-events',
                  'Events and special nights',
                  st.notifyEvents,
                  (v) => c.setNudges((s) => s.copyWith(notifyEvents: v)),
                ),
                if (Social.on && ref.read(socialProvider.notifier).canNotify)
                  toggle(
                    'set-nudge-friends',
                    'Friends, clan and league',
                    st.notifyFriends,
                    ref.read(socialProvider.notifier).setNotify,
                  ),
                Txt(
                  'At most 2 a day, never between 22:00 and 08:00.',
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
              head('Comfort'),
              toggle(
                'set-motion',
                'Reduced motion',
                st.reducedMotion,
                (v) => c.updateSettings((s) => s.copyWith(reducedMotion: v)),
              ),
              toggle(
                'set-larger-text',
                'Larger text',
                st.largerText,
                (v) => c.updateSettings((s) => s.copyWith(largerText: v)),
              ),
              toggle(
                'set-battery',
                'Battery saver (30 fps)',
                st.batterySaver,
                (v) => c.updateSettings((s) => s.copyWith(batterySaver: v)),
              ),
              head('Game'),
              toggle(
                'set-confirm-spend',
                'Ask before big spends',
                st.confirmSpend,
                (v) => c.updateSettings((s) => s.copyWith(confirmSpend: v)),
              ),
              toggle(
                'set-scientific',
                'Scientific numbers (1.23e15)',
                st.scientific,
                (v) => c.updateSettings((s) => s.copyWith(scientific: v)),
              ),
              ListTile(
                key: const Key('set-language'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.translate_rounded),
                title: Txt('Language', style: baloo(15)),
                subtitle: Txt(
                  st.language.isEmpty
                      ? tr('Same as the phone ({0})', [
                          I18n.languages[I18n.language],
                        ])
                      : I18n.languages[st.language] ?? 'English',
                  style: baloo(14, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    showGameSheet<void>(context, (_) => const LanguageSheet()),
              ),
              const CloudSaveTile(),
              ListTile(
                key: const Key('set-restore'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restore_rounded),
                title: Txt('Restore purchases', style: baloo(15)),
                onTap: c.restorePurchases,
              ),
              const Divider(),
              ListTile(
                key: const Key('open-ask-luma'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Palette.moonGold,
                ),
                title: Txt('Ask Luma', style: baloo(15)),
                subtitle: Txt(
                  'Hear her lessons again',
                  style: baloo(14, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => AskLumaSheet.open(context),
              ),
              ListTile(
                key: const Key('open-guide'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_rounded),
                title: Txt('What is what?', style: baloo(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => GameGuide.open(context, page: GuidePage.town),
              ),
              if (c.privacyOptionsRequired)
                ListTile(
                  key: const Key('privacy-choices'),
                  contentPadding: EdgeInsets.zero,
                  title: Txt('Privacy choices', style: baloo(15)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: c.showPrivacyOptions,
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Txt('Privacy policy', style: baloo(15)),
                subtitle: Txt(
                  Links.privacyPolicy,
                  style: baloo(14, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: () => Links.open(Links.privacyPolicy),
              ),
              ListTile(
                key: const Key('support'),
                contentPadding: EdgeInsets.zero,
                title: Txt('Help and feedback', style: baloo(15)),
                subtitle: Txt(
                  'Report a bug or send an idea',
                  style: baloo(14, color: Palette.textDim),
                ),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: () => Links.open(Links.support),
              ),
              ListTile(
                key: const Key('credits'),
                contentPadding: EdgeInsets.zero,
                title: Txt('Credits', style: baloo(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  CalmRoute<void>(
                    builder: (_) => const UiZoom(child: CreditsScreen()),
                  ),
                ),
              ),
              if (canEnterCode && !Social.on) ...[
                const Divider(),
                Txt('Got an invite code?', style: baloo(15, weight: 700)),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('invite-field'),
                        controller: _code,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(hintText: tr('DREAM-XXXX')),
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
                      child: const Txt('Apply'),
                    ),
                  ],
                ),
              ],
              const Divider(),
              if (Social.on)
                ListTile(
                  key: const Key('open-safety'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shield_rounded),
                  title: Txt('Friends and chat', style: baloo(15)),
                  subtitle: Txt(
                    'Chat rooms, the rules, delete my account',
                    style: baloo(14, color: Palette.textDim),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => SafetySheet.open(context),
                ),
              ListTile(
                key: const Key('delete-save'),
                contentPadding: EdgeInsets.zero,
                title: Txt(
                  'Delete save',
                  style: baloo(15, color: Palette.danger),
                ),
                onTap: () => confirmDeleteSave(context, ref),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                key: const Key('version'),
                // Testers hold it to skip days; in the store build it does
                // nothing.
                onLongPress: TestTools.enabled
                    ? () => showGameSheet<void>(
                        context,
                        (_) => const TesterSheet(),
                      )
                    : null,
                child: Txt(
                  tr('Dreamloom {0}', [Links.version]),
                  textAlign: TextAlign.center,
                  style: baloo(14, color: Palette.textDim),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
