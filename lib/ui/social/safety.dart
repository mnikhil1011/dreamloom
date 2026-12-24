import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/social.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';

/// Before anything typed is shared: the rules, and the age question once.
/// True when they are accepted (now or before).
Future<bool> readyToWrite(BuildContext context, WidgetRef ref) async {
  if (ref.read(gameProvider).game?.social.rules ?? false) return true;
  return await showGameDialog<bool>(context, (_) => const RulesDialog()) ??
      false;
}

/// The rules in four lines. With [ask] also the age question and "I agree".
class RulesDialog extends ConsumerStatefulWidget {
  const RulesDialog({super.key, this.ask = true});

  final bool ask;

  @override
  ConsumerState<RulesDialog> createState() => _RulesDialogState();
}

class _RulesDialogState extends ConsumerState<RulesDialog> {
  int? _month;
  int? _year;
  bool _sending = false;

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  Future<void> _agree(DateTime now) async {
    setState(() => _sending = true);
    final ok = await ref
        .read(socialProvider.notifier)
        .acceptRules(young: SocialRules.isYoung(_year!, _month!, now));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(gameProvider.notifier).now;
    return GameDialog(
      title: 'Kind dreams only',
      centreActions: true,
      content: Column(
        key: const Key('rules'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, words) in const [
            (
              Icons.favorite_rounded,
              'Be kind. No insults, threats, hate or anything sexual.',
            ),
            (
              Icons.lock_rounded,
              'Keep names, numbers, addresses and links to yourself.',
            ),
            (Icons.block_rounded, 'No ads, no spam, no selling.'),
            (
              Icons.flag_rounded,
              'Report what breaks the rules. We remove it, and mute or ban.',
            ),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(icon, color: Palette.moonGold, size: 24),
                  const SizedBox(width: 10),
                  Expanded(child: Txt(words, style: baloo(15, height: 1.25))),
                ],
              ),
            ),
          if (widget.ask) ...[
            const Divider(),
            Txt(
              'When were you born?',
              textAlign: TextAlign.center,
              style: baloo(15, weight: 800),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              children: [
                DropdownButton<int>(
                  key: const Key('birth-month'),
                  value: _month,
                  hint: Txt('Month', style: baloo(15)),
                  dropdownColor: Palette.cardHigh,
                  menuMaxHeight: 320,
                  items: [
                    for (final (i, m) in _months.indexed)
                      DropdownMenuItem(
                        value: i + 1,
                        child: Txt(m, style: baloo(15)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _month = v),
                ),
                DropdownButton<int>(
                  key: const Key('birth-year'),
                  value: _year,
                  hint: Txt('Year', style: baloo(15)),
                  dropdownColor: Palette.cardHigh,
                  menuMaxHeight: 320,
                  items: [
                    for (var y = now.year; y > now.year - 100; y--)
                      DropdownMenuItem(
                        value: y,
                        child: Text('$y', style: baloo(15)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _year = v),
                ),
              ],
            ),
            Txt(
              'The date stays on this phone.',
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
          ],
        ],
      ),
      actions: [
        if (widget.ask)
          PopButton(
            key: const Key('rules-ok'),
            onPressed: _month == null || _year == null || _sending
                ? null
                : () => _agree(now),
            child: const Txt('I agree'),
          )
        else
          PopButton(
            onPressed: () => Navigator.pop(context),
            child: const Txt('Close'),
          ),
      ],
    );
  }
}

/// Why something is reported, then off it goes. True when it did.
Future<bool> reportDialog(
  BuildContext context,
  WidgetRef ref,
  Map<String, Object?> about,
) async {
  final c = ref.read(socialProvider.notifier);
  final why = await showGameDialog<String>(
    context,
    (context) => GameDialog(
      title: 'What is wrong?',
      content: Column(
        key: const Key('report'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (id, words) in const [
            ('rude', 'Rude or hateful'),
            ('sexual', 'Sexual'),
            ('threat', 'A threat, or somebody in danger'),
            ('spam', 'Spam or ads'),
            ('private', 'Private details'),
            ('other', 'Something else'),
          ])
            ListTile(
              key: Key('why-$id'),
              contentPadding: EdgeInsets.zero,
              title: Txt(words, style: baloo(15)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, id),
            ),
        ],
      ),
      actions: const [],
    ),
  );
  return why != null && await c.report(about, why);
}

/// Rooms on or off, the rules, and the way out (from Settings).
class SafetySheet extends ConsumerWidget {
  const SafetySheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const SafetySheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => m.game?.social));
    if (s == null) return const SizedBox.shrink();
    final game = ref.read(gameProvider.notifier);
    return Column(
      key: const Key('safety'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Friends and chat'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              SwitchListTile(
                key: const Key('show-global'),
                contentPadding: EdgeInsets.zero,
                title: Txt('Show the chat for everyone', style: baloo(15)),
                value: !s.hideGlobal,
                onChanged: (on) => game.social(
                  (g) => g.copyWith(social: g.social.copyWith(hideGlobal: !on)),
                ),
              ),
              SwitchListTile(
                key: const Key('show-clan'),
                contentPadding: EdgeInsets.zero,
                title: Txt('Show clan chat', style: baloo(15)),
                value: !s.hideClan,
                onChanged: (on) => game.social(
                  (g) => g.copyWith(social: g.social.copyWith(hideClan: !on)),
                ),
              ),
              ListTile(
                key: const Key('read-rules'),
                contentPadding: EdgeInsets.zero,
                title: Txt('The rules', style: baloo(15)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showGameDialog<bool>(
                  context,
                  (_) => const RulesDialog(ask: false),
                ),
              ),
              if (!s.left)
                ListTile(
                  key: const Key('delete-account'),
                  contentPadding: EdgeInsets.zero,
                  title: Txt(
                    'Delete my account',
                    style: baloo(15, color: Palette.danger),
                  ),
                  subtitle: Txt(
                    'Name, friends, clan and chat',
                    style: baloo(14, color: Palette.textDim),
                  ),
                  onTap: () => showGameDialog<void>(
                    context,
                    (_) => const _DeleteAccount(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeleteAccount extends ConsumerStatefulWidget {
  const _DeleteAccount();

  @override
  ConsumerState<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends ConsumerState<_DeleteAccount> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => GameDialog(
    title: 'Delete my account?',
    content: Txt(
      'Your name, friends, clan, league, gifts and chat messages are '
      'removed from our server for good. Your town on this phone stays.',
      style: baloo(15),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Txt('Cancel'),
      ),
      FilledButton(
        key: const Key('delete-account-yes'),
        style: FilledButton.styleFrom(backgroundColor: Palette.danger),
        onPressed: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                final ok = await ref
                    .read(socialProvider.notifier)
                    .deleteAccount();
                if (!context.mounted) return;
                if (ok) {
                  Navigator.pop(context);
                } else {
                  setState(() => _busy = false);
                }
              },
        child: const Txt('Delete'),
      ),
    ],
  );
}
