import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/social.dart';
import '../../services/chat_data.dart';
import '../../services/social_service.dart';
import '../islands/garden/garden_parts.dart' show shortLeft;
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'player_look.dart';
import 'player_profile.dart';
import 'safety.dart';

/// The two rooms: the clan's, and one for everybody.
class ChatTab extends ConsumerStatefulWidget {
  const ChatTab({super.key});

  @override
  ConsumerState<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<ChatTab> {
  final _text = TextEditingController();
  late ChatRoom _room = ref.read(socialProvider).clan != null
      ? ChatRoom.clan
      : ChatRoom.global;
  ChatView? _view;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
    if (ref.read(servicesProvider).autoTick) {
      _again = Timer.periodic(Social.chatEvery, (_) => unawaited(_read()));
    }
  }

  @override
  void dispose() {
    _again?.cancel();
    _text.dispose();
    super.dispose();
  }

  bool get _hidden {
    final s = ref.read(gameProvider).game?.social;
    return s == null || (_room == ChatRoom.clan ? s.hideClan : s.hideGlobal);
  }

  Future<void> _read() async {
    if (_hidden) return;
    final room = _room;
    final v = await ref.read(socialProvider.notifier).readRoom(room);
    if (mounted && v != null && room == _room) setState(() => _view = v);
  }

  void _go(ChatRoom room) {
    setState(() {
      _room = room;
      _view = null;
    });
    unawaited(_read());
  }

  Future<void> _say({String? phrase, String? sticker}) async {
    final typed = phrase == null && sticker == null;
    final words = _text.text.trim();
    if (typed && words.isEmpty) return;
    if (typed && !await readyToWrite(context, ref)) return;
    if (!mounted) return;
    final why = await ref
        .read(socialProvider.notifier)
        .say(
          _room,
          text: typed ? words : null,
          phrase: phrase,
          sticker: sticker,
        );
    if (!mounted) return;
    if (why != null) {
      ref.read(gameProvider.notifier).say(why);
    } else if (typed) {
      _text.clear();
    }
    await _read();
  }

  Future<void> _open(ChatLine m) async {
    final gone = await showGameDialog<bool>(
      context,
      (_) => _LineDialog(m, _room),
    );
    if (gone ?? false) await _read();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(gameProvider.select((m) => m.game?.social));
    final busy = ref.watch(
      socialProvider.select((s) => s.busy.contains('chat')),
    );
    final hidden = s != null && _hidden;
    final v = _view;
    final shut = v?.shut;
    final open = !hidden && v != null && shut == null;
    return Column(
      key: const Key('chat'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final (room, name) in const [
              (ChatRoom.clan, 'My clan'),
              (ChatRoom.global, 'Everyone'),
            ])
              Expanded(
                child: Semantics(
                  selected: room == _room,
                  child: TextButton(
                    key: Key('room-${room.name}'),
                    onPressed: () => _go(room),
                    child: Txt(
                      name,
                      style: baloo(
                        15,
                        weight: 800,
                        color: room == _room
                            ? Palette.moonGold
                            : Palette.textDim,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Flexible(
          child: ListView(
            reverse: true,
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 6, bottom: 6),
            children: [
              if (hidden)
                const _Middle('You switched this room off in Settings.')
              else if (shut == 'rules') ...[
                Center(
                  child: PopButton(
                    key: const Key('room-rules'),
                    onPressed: () async {
                      if (await readyToWrite(context, ref)) await _read();
                    },
                    child: const Txt('Read the rules'),
                  ),
                ),
                const _Middle(
                  'This room is for dreamers of 16 and over. The rules and '
                  'your age come first.',
                ),
              ] else if (shut != null)
                _Middle(
                  _room == ChatRoom.clan
                      ? 'Join a clan to talk with it.'
                      : shut == 'new'
                      ? 'This room opens a day after your start, with your '
                            'first Dawn.'
                      : 'This room is for dreamers of 16 and over.',
                  key: const Key('room-shut'),
                )
              else if (v == null)
                const _Middle('Listening…')
              else ...[
                if (v.lines.isEmpty)
                  const _Middle('All quiet. Say the first hello!'),
                for (final m in v.lines.reversed) _Line(m, () => _open(m)),
                _News(_room),
                if (ref.read(socialProvider.notifier).practice)
                  Txt(
                    'Practice: these Dreamfolk stand in until the game’s server is ready.',
                    key: const Key('practice-note'),
                    style: baloo(14, color: Palette.textDim),
                  ),
              ],
            ],
          ),
        ),
        if (open) ...[
          if (v.mutedUntil case final until?)
            _Notice(
              until.year > 9999 || until.difference(DateTime.now()).inDays > 400
                  ? 'You can’t type in the chat any more. Phrases still work.'
                  : tr('Typing opens again in {0}. Phrases still work.', [
                      shortLeft(until.difference(DateTime.now())),
                    ]),
            )
          else if (v.warned)
            const _Notice(
              'A message of yours was removed. Please keep to the rules.',
            ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            _Ready(busy: busy, say: _say),
          if (v.mutedUntil == null && !v.young)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('chat-text'),
                    controller: _text,
                    minLines: 1,
                    maxLines: 3,
                    style: baloo(15),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _say(),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(Social.textMax),
                    ],
                    decoration: InputDecoration(
                      hintText: tr('Say something kind'),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('chat-send'),
                  tooltip: tr('Send'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: busy ? null : _say,
                  icon: const Icon(Icons.send_rounded, color: Palette.moonGold),
                ),
              ],
            ),
        ],
      ],
    );
  }
}

class _Middle extends StatelessWidget {
  const _Middle(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
    child: Txt(
      words,
      textAlign: TextAlign.center,
      style: baloo(15, weight: 700, color: Palette.textDim),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Txt(
      words,
      key: const Key('chat-notice'),
      textAlign: TextAlign.center,
      style: baloo(14, color: Palette.danger),
    ),
  );
}

/// What the game itself has to say, above the talk and marked as such.
class _News extends ConsumerWidget {
  const _News(this.room);

  final ChatRoom room;

  static const List<String> _tips = [
    'Tap a line to see who said it, or to report it.',
    'A gift to a friend costs nothing and earns you Kindness.',
    'League points fill your clan’s chest too.',
    'Water a friend’s Dream Tree and they earn dream dust.',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(gameProvider.notifier).now;
    final l = ref.watch(socialProvider.select((s) => s.league));
    final left = l?.endsAt.difference(now) ?? Duration.zero;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_rounded, size: 22, color: Palette.moonGold),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  'From the game',
                  style: baloo(14, weight: 800, color: Palette.moonGold),
                ),
                Txt(
                  room == ChatRoom.global &&
                          left > Duration.zero &&
                          left < const Duration(hours: 24)
                      ? tr('The league week ends in {0}.', [shortLeft(left)])
                      : _tips[now.day % _tips.length],
                  style: baloo(14, color: Palette.textDim, height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.m, this.open);

  final ChatLine m;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final words = m.sticker.isNotEmpty
        ? StickerPicture(m.sticker, size: 56)
        : m.phrase.isNotEmpty
        ? Txt(Social.phrases[m.phrase] ?? '…', style: baloo(15, height: 1.25))
        : Text(m.text, style: baloo(15, height: 1.25));
    final bubble = Container(
      padding: m.sticker.isNotEmpty
          ? const EdgeInsets.all(2)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: m.sticker.isNotEmpty
          ? null
          : BoxDecoration(
              color: m.me ? const Color(0xFF5A4BC4) : const Color(0x24FFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
      child: words,
    );
    if (m.me) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(56, 3, 0, 3),
        child: Align(alignment: Alignment.centerRight, child: bubble),
      );
    }
    return InkWell(
      key: Key('line-${m.id}'),
      borderRadius: BorderRadius.circular(16),
      onTap: open,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.fromLTRB(0, 3, 24, 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PlayerFace(m.avatar, size: 38),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    style: baloo(14, weight: 700, color: Palette.windowGlow),
                  ),
                  bubble,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line up close: who said it, and what can be done about it.
class _LineDialog extends ConsumerWidget {
  const _LineDialog(this.m, this.room);

  final ChatLine m;
  final ChatRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    return GameDialog(
      title: m.name,
      centreActions: true,
      content: Column(
        key: const Key('line'),
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerFace(m.avatar, size: 80),
          const SizedBox(height: 8),
          if (m.sticker.isNotEmpty)
            StickerPicture(m.sticker, size: 56)
          else if (m.phrase.isNotEmpty)
            Txt(Social.phrases[m.phrase] ?? '…', style: baloo(15))
          else
            Text(m.text, textAlign: TextAlign.center, style: baloo(15)),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('line-profile'),
            onPressed: () => showGameDialog<void>(
              context,
              (_) => PlayerProfile(
                PlayerCard(uid: m.uid, name: m.name, avatar: m.avatar),
              ),
            ),
            child: const Txt('See their profile'),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('line-report'),
          onPressed: () async {
            final ok = await reportDialog(context, ref, {
              'room': room.name,
              'id': m.id,
            });
            if (ok && context.mounted) Navigator.pop(context, true);
          },
          child: const Txt('Report'),
        ),
        TextButton(
          key: const Key('line-block'),
          onPressed: () async {
            await c.block(m.uid);
            if (context.mounted) Navigator.pop(context, true);
          },
          child: Txt('Block', style: baloo(14, color: Palette.danger)),
        ),
      ],
    );
  }
}

/// Stickers and ready phrases in one row to swipe.
class _Ready extends StatelessWidget {
  const _Ready({required this.busy, required this.say});

  final bool busy;
  final Future<void> Function({String? phrase, String? sticker}) say;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const Key('ready'),
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final s in Social.stickers)
          Semantics(
            button: true,
            label: tr('Sticker: {0}', [tr(s)]),
            excludeSemantics: true,
            child: InkResponse(
              key: Key('say-$s'),
              radius: 26,
              onTap: busy ? null : () => say(sticker: s),
              child: SizedBox.square(
                dimension: 48,
                child: Center(child: StickerPicture(s, size: 36)),
              ),
            ),
          ),
        for (final p in Social.phrases.entries)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ActionChip(
              key: Key('phrase-${p.key}'),
              label: Txt(p.value, style: baloo(14, weight: 700)),
              onPressed: busy ? null : () => say(phrase: p.key),
            ),
          ),
      ],
    ),
  );
}
