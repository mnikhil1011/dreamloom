import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/social.dart';
import '../../game/engine/social.dart';
import '../../services/social_service.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'player_look.dart';
import 'qr_code.dart';
import 'visit_screen.dart';

/// Friends (1.7): your card, who asks, your friends, and the way to bring
/// more.
class SocialSheet extends ConsumerStatefulWidget {
  const SocialSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const SocialSheet());

  @override
  ConsumerState<SocialSheet> createState() => _SocialSheetState();
}

class _SocialSheetState extends ConsumerState<SocialSheet> {
  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(ref.read(socialProvider.notifier).sync));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(socialProvider);
    final c = ref.read(socialProvider.notifier);
    return Column(
      key: const Key('social-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(
          'Friends',
          picture: const IslandPic('menu_friends', height: 64),
          purse: s.me == null
              ? null
              : Txt(
                  tr('{0} of {1}', [s.friends.length, Social.maxFriends]),
                  style: baloo(14, color: Palette.textDim),
                ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (c.practice)
                    const _Note(
                      'Practice: these Dreamfolk stand in until the game’s server is ready.',
                      key: Key('practice-note'),
                    ),
                  if (s.me == null)
                    _NoAnswer(offline: s.offline, retry: c.sync)
                  else ...[
                    if (s.offline)
                      const _Note(
                        'Offline. Showing what was here last.',
                        key: Key('offline-note'),
                      ),
                    _MyCard(s.me!, freeName: s.nameIsFree),
                    if (s.gifts.isNotEmpty) _Gifts(s.gifts),
                    for (final a in s.asking) _Asks(a),
                    const SizedBox(height: 6),
                    _Friends(s.friends),
                    if (s.friends.where((f) => f.canGift).length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Center(
                          child: PopButton(
                            key: const Key('gift-all'),
                            onPressed: s.busy.contains('gifts')
                                ? null
                                : c.sendGifts,
                            child: const Txt('Send everyone a gift'),
                          ),
                        ),
                      ),
                    if (s.visitors.isNotEmpty) _Visitors(s),
                    const SizedBox(height: 12),
                    _InvitePath(s.invited),
                    if (s.asked.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Txt(
                          tr('Waiting for {0}', [
                            s.asked.map((a) => a.name).join(', '),
                          ]),
                          key: const Key('asked'),
                          style: baloo(14, color: Palette.textDim),
                        ),
                      ),
                    if (s.blocked.isNotEmpty) _Blocked(s.blocked),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Txt(text, style: baloo(14, color: Palette.textDim)),
  );
}

class _NoAnswer extends StatelessWidget {
  const _NoAnswer({required this.offline, required this.retry});

  final bool offline;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        const IslandPic('menu_friends', height: 90, silhouette: true),
        const SizedBox(height: 10),
        Txt(
          offline
              ? 'Your friends are a connection away.'
              : 'Looking for your friends…',
          textAlign: TextAlign.center,
          style: baloo(15, weight: 700),
        ),
        if (offline) ...[
          const SizedBox(height: 10),
          PopButton(
            key: const Key('social-retry'),
            onPressed: retry,
            child: const Txt('Try again'),
          ),
        ],
      ],
    ),
  );
}

/// You, as others see you. The pencil changes name and nightcap.
class _MyCard extends StatelessWidget {
  const _MyCard(this.me, {required this.freeName});

  final PlayerCard me;
  final bool freeName;

  @override
  Widget build(BuildContext context) => TileCard(
    accent: PlayerFace.colorOf(me.avatar),
    child: Row(
      children: [
        PlayerFace(me.avatar, size: 64),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                me.name,
                key: const Key('my-name'),
                style: baloo(18, weight: 800, height: 1.15),
              ),
              const SizedBox(height: 4),
              PlayerFacts(me, centred: false),
            ],
          ),
        ),
        IconButton(
          key: const Key('edit-me'),
          tooltip: tr('Change your name and nightcap'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => showGameDialog<void>(
            context,
            (_) => _EditMe(me, freeName: freeName),
          ),
          icon: const Icon(Icons.edit_rounded, color: Palette.windowGlow),
        ),
      ],
    ),
  );
}

/// Gifts that wait: who sent them, with their stickers, one tap for all.
class _Gifts extends ConsumerWidget {
  const _Gifts(this.gifts);

  final List<InboxItem> gifts;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TileCard(
      key: const Key('gifts'),
      lit: true,
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final g in gifts.take(6))
                  Semantics(
                    label: tr('A gift from {0}', [g.from]),
                    child: SizedBox(
                      width: 52,
                      height: 48,
                      child: Stack(
                        children: [
                          PlayerFace(g.avatar, size: 44),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: StickerPicture(g.sticker, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopButton(
            key: const Key('open-gifts'),
            onPressed: () async {
              final got = await ref.read(socialProvider.notifier).openGifts();
              if (!context.mounted || got <= 0) return;
              flyToCounter(
                context,
                icon: 'cur_dreamlight',
                from: MediaQuery.sizeOf(context).center(Offset.zero),
                count: 10,
              );
            },
            child: Txt(
              gifts.length == 1
                  ? 'Open it!'
                  : tr('Open {0} gifts', [gifts.length]),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Who came by, and all the sparkles so far.
class _Visitors extends StatelessWidget {
  const _Visitors(this.s);

  final SocialModel s;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: TileCard(
      key: const Key('visitors'),
      accent: Palette.aurora[1],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Txt('Who came by', style: baloo(15, weight: 800)),
              ),
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: Palette.moonGold,
              ),
              Txt(' ${s.sparkles}', style: baloo(15, weight: 800)),
            ],
          ),
          for (final v in s.visitors.take(3))
            Row(
              children: [
                PlayerFace(v.avatar, size: 36),
                const SizedBox(width: 8),
                Expanded(
                  child: Txt(
                    v.watered
                        ? tr('{0} watered your tree', [v.name])
                        : tr('{0} left a sparkle', [v.name]),
                    style: baloo(14, height: 1.2),
                  ),
                ),
                if (s.friends.any((f) => f.uid == v.uid))
                  TextButton(
                    key: Key('visit-back-${v.uid}'),
                    onPressed: () => VisitScreen.open(
                      context,
                      s.friends.firstWhere((f) => f.uid == v.uid),
                    ),
                    child: const Txt('Visit back'),
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Somebody wants to be friends.
class _Asks extends ConsumerWidget {
  const _Asks(this.who);

  final PlayerCard who;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final busy = ref.watch(
      socialProvider.select((s) => s.busy.contains(who.uid)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TileCard(
        lit: true,
        accent: Palette.aurora[1],
        child: Row(
          children: [
            PlayerFace(who.avatar, size: 48),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(who.name, style: baloo(15, weight: 800, height: 1.15)),
                  Txt(
                    'wants to be friends',
                    style: baloo(14, color: Palette.textDim),
                  ),
                ],
              ),
            ),
            IconButton(
              key: Key('no-${who.uid}'),
              tooltip: tr('No thanks, {0}', [who.name]),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: busy ? null : () => c.answer(who.uid, yes: false),
              icon: const Icon(Icons.close_rounded, color: Palette.textDim),
            ),
            PopButton(
              key: Key('yes-${who.uid}'),
              minWidth: 56,
              semanticLabel: tr('Be friends with {0}', [who.name]),
              onPressed: busy ? null : () => c.answer(who.uid, yes: true),
              child: const Txt('Yes!'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Friends extends StatelessWidget {
  const _Friends(this.friends);

  final List<PlayerCard> friends;

  @override
  Widget build(BuildContext context) => TileGrid(
    tile: 104,
    children: [
      for (final f in friends)
        PicTile(
          tapKey: Key('friend-${f.uid}'),
          onTap: () => showGameDialog<void>(context, (_) => _Profile(f)),
          accent: PlayerFace.colorOf(f.avatar),
          picture: PlayerFace(f.avatar, size: 62),
          height: 62,
          name: f.name,
          line: lastSeen(f),
          extra: [Center(child: Hearts(f.points))],
          corner: f.canGift ? const IslandPic('menu_gift', height: 26) : null,
          lineColor: f.away == 0 ? Palette.aurora[1] : Palette.textDim,
        ),
      PicTile(
        tapKey: const Key('add-friend'),
        onTap: () => showGameDialog<void>(context, (_) => const _AddFriend()),
        accent: Palette.moonGold,
        picture: const Icon(
          Icons.add_circle_rounded,
          size: 50,
          color: Palette.moonGold,
        ),
        height: 62,
        name: 'Add a friend',
      ),
    ],
  );
}

/// A friend up close.
class _Profile extends ConsumerWidget {
  const _Profile(this.who);

  final PlayerCard who;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final model = ref.watch(socialProvider);
    // The latest word on them: gifts given while this is open.
    final f = model.friends.where((f) => f.uid == who.uid).firstOrNull ?? who;
    Future<void> sure(
      String title,
      String line,
      String yes,
      Future<void> Function(String) then,
    ) async {
      final ok = await showGameDialog<bool>(
        context,
        (context) => GameDialog(
          title: title,
          content: Txt(line, style: baloo(15)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Txt('Cancel'),
            ),
            FilledButton(
              key: const Key('sure'),
              style: FilledButton.styleFrom(backgroundColor: Palette.danger),
              onPressed: () => Navigator.pop(context, true),
              child: Txt(yes),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      Navigator.pop(context);
      await then(who.uid);
    }

    return GameDialog(
      title: who.name,
      centreActions: true,
      content: Column(
        key: const Key('profile'),
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerFace(who.avatar, size: 100),
          const SizedBox(height: 6),
          Txt(lastSeen(who), style: baloo(14, color: Palette.textDim)),
          const SizedBox(height: 8),
          PlayerFacts(who),
          const SizedBox(height: 8),
          Hearts(f.points, size: 22),
          const SizedBox(height: 10),
          PopButton(
            key: const Key('visit-friend'),
            onPressed: () => VisitScreen.open(context, f),
            child: const Txt('Visit their town'),
          ),
          const SizedBox(height: 12),
          Txt(
            f.canGift ? 'Send a gift with…' : 'Gift sent for today',
            key: const Key('gift-line'),
            style: baloo(14, weight: 700, color: Palette.moonGold),
          ),
          if (f.canGift)
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final sticker in Social.stickers)
                  Semantics(
                    button: true,
                    label: tr('Send a gift: {0}', [tr(sticker)]),
                    child: InkResponse(
                      key: Key('sticker-$sticker'),
                      radius: 26,
                      onTap: model.busy.contains(f.uid)
                          ? null
                          : () async {
                              final why = await c.sendGift(
                                f.uid,
                                sticker: sticker,
                              );
                              if (why != null) {
                                ref.read(gameProvider.notifier).say(why);
                              }
                            },
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(child: StickerPicture(sticker)),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('remove-friend'),
          onPressed: () => sure(
            tr('Part ways with {0}?', [who.name]),
            'You can be friends again any time.',
            'Remove',
            c.removeFriend,
          ),
          child: const Txt('Remove'),
        ),
        TextButton(
          key: const Key('block-player'),
          onPressed: () => sure(
            tr('Block {0}?', [who.name]),
            'You won’t see each other anywhere in the game. They are not told.',
            'Block',
            c.block,
          ),
          child: Txt('Block', style: baloo(14, color: Palette.danger)),
        ),
      ],
    );
  }
}

class _EditMe extends ConsumerStatefulWidget {
  const _EditMe(this.me, {required this.freeName});

  final PlayerCard me;
  final bool freeName;

  @override
  ConsumerState<_EditMe> createState() => _EditMeState();
}

class _EditMeState extends ConsumerState<_EditMe> {
  late final _name = TextEditingController(text: widget.me.name);
  late String _cap = SocialController.avatar(ref.read(gameProvider).game!);
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = ref.read(socialProvider.notifier);
    if (_name.text.trim() != widget.me.name) {
      final problem = await c.rename(_name.text);
      if (!mounted) return;
      if (problem != null) {
        setState(() => _problem = problem);
        return;
      }
    }
    if (_cap != SocialController.avatar(ref.read(gameProvider).game!)) {
      await c.pickAvatar(_cap);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(
      socialProvider.select((s) => s.busy.contains('name')),
    );
    final changed = _name.text.trim() != widget.me.name;
    return GameDialog(
      title: 'This is you',
      centreActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerFace(_cap, size: 96),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final (i, id) in Social.avatars.keys.indexed)
                Semantics(
                  button: true,
                  selected: id == _cap,
                  label: tr('Nightcap {0}', [i + 1]),
                  child: InkResponse(
                    key: Key('cap-$id'),
                    radius: 24,
                    onTap: () => setState(() => _cap = id),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: PlayerFace.colorOf(id),
                            border: Border.all(
                              width: 3,
                              color: id == _cap
                                  ? Palette.text
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          _KindCaps(
            chosen: _cap,
            pick: (id) => setState(() {
              _cap = id;
              _problem = null;
            }),
            problem: (why) => setState(() => _problem = why),
          ),
          TextField(
            key: const Key('name-field'),
            controller: _name,
            maxLength: Social.nameMax,
            textAlign: TextAlign.center,
            style: baloo(18, weight: 800),
            decoration: InputDecoration(
              errorText: _problem == null ? null : tr(_problem!),
              errorMaxLines: 3,
              counterText: '',
            ),
            onChanged: (_) => setState(() => _problem = null),
          ),
          const SizedBox(height: 6),
          Txt(
            'Everyone can see it: not your real name, please.',
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
        ],
      ),
      actions: [
        PopButton(
          key: const Key('save-me'),
          onPressed: busy ? null : _save,
          child: changed && !widget.freeName
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Txt('Save'),
                    const SizedBox(width: 6),
                    const GameIcon('cur_star', size: 18),
                    Txt(' ${Social.nameStars}'),
                  ],
                )
              : const Txt('Save'),
        ),
      ],
    );
  }
}

/// Nightcaps that Kindness buys: tap a dear one to buy it, an owned one to
/// wear it.
class _KindCaps extends ConsumerWidget {
  const _KindCaps({
    required this.chosen,
    required this.pick,
    required this.problem,
  });

  final String chosen;
  final ValueChanged<String> pick;
  final ValueChanged<String> problem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(socialProvider);
    final c = ref.read(socialProvider.notifier);
    return Column(
      children: [
        Txt(
          tr('Kindness: {0}', [s.kindness]),
          key: const Key('kindness'),
          style: baloo(14, weight: 800, color: const Color(0xFFFF9FC8)),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final e in Social.kindCaps.entries)
              Semantics(
                button: true,
                selected: e.key == chosen,
                label: s.owned.contains(e.key)
                    ? tr('Special nightcap')
                    : tr('Special nightcap for {0} Kindness', [e.value.$2]),
                excludeSemantics: true,
                child: InkResponse(
                  key: Key('cap-${e.key}'),
                  radius: 28,
                  onTap: () async {
                    if (!s.owned.contains(e.key)) {
                      if (s.kindness < e.value.$2) {
                        problem('Send gifts to earn more Kindness');
                        return;
                      }
                      final why = await c.buyCap(e.key);
                      if (why != null) {
                        problem(why);
                        return;
                      }
                    }
                    pick(e.key);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              width: 2,
                              color: e.key == chosen
                                  ? Palette.text
                                  : Colors.transparent,
                            ),
                          ),
                          child: PlayerFace(e.key, size: 40),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (s.owned.contains(e.key))
                              const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Palette.moonGold,
                              )
                            else ...[
                              const Icon(
                                Icons.favorite_rounded,
                                size: 14,
                                color: Color(0xFFFF9FC8),
                              ),
                              Txt('${e.value.$2}', style: baloo(14)),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Your code to give, or theirs to type.
class _AddFriend extends ConsumerStatefulWidget {
  const _AddFriend();

  @override
  ConsumerState<_AddFriend> createState() => _AddFriendState();
}

class _AddFriendState extends ConsumerState<_AddFriend> {
  final _code = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final problem = await ref
        .read(socialProvider.notifier)
        .addByCode(_code.text);
    if (!mounted) return;
    if (problem == null) {
      Navigator.pop(context);
    } else {
      setState(() => _problem = problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(socialProvider);
    final code = s.me?.code;
    final busy = s.busy.contains('code');
    final game = ref.read(gameProvider.notifier);
    return GameDialog(
      title: 'Add a friend',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (code != null) ...[
            Center(child: QrPicture(game.inviteLink())),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: SelectableText(
                    code,
                    key: const Key('my-code'),
                    style: baloo(22, weight: 800, color: Palette.moonGold),
                  ),
                ),
                IconButton(
                  tooltip: tr('Copy code'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => Clipboard.setData(ClipboardData(text: code)),
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
            Center(
              child: PopButton(
                key: const Key('share-invite'),
                onPressed: game.shareInvite,
                child: const Txt('Send my link'),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('code-field'),
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  style: baloo(16, weight: 700),
                  decoration: InputDecoration(
                    hintText: tr('Their code'),
                    errorText: _problem == null ? null : tr(_problem!),
                    errorMaxLines: 3,
                  ),
                  onChanged: (_) => setState(() => _problem = null),
                ),
              ),
              const SizedBox(width: 8),
              PopButton(
                key: const Key('code-add'),
                minWidth: 64,
                onPressed: busy || _code.text.trim().isEmpty ? null : _add,
                child: const Txt('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The four steps of an invited friend, with what both sides get, and how
/// far each friend has come.
class _InvitePath extends ConsumerWidget {
  const _InvitePath(this.invited);

  final List<InvitedFriend> invited;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final next = Balance.inviteLadder
        .where((t) => t.friends > g.friendsWhoCount)
        .firstOrNull;
    return TileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Txt(
            'Bring a friend, dream together',
            textAlign: TextAlign.center,
            style: baloo(16, weight: 800),
          ),
          Txt(
            'Gifts for both of you as they play',
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
          const SizedBox(height: 4),
          TileGrid(
            tile: 104,
            children: [
              for (final s in Social.steps)
                PicTile(
                  picture: IslandPic(
                    s.lantern ? 'opening_lantern' : s.picture,
                    height: 52,
                  ),
                  height: 52,
                  name: s.label,
                  extra: [_StepGifts(s)],
                ),
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: PopButton(
              key: const Key('invite-button'),
              onPressed: ref.read(gameProvider.notifier).shareInvite,
              child: const Txt('Invite a friend'),
            ),
          ),
          for (final (i, f) in invited.indexed)
            Padding(
              key: Key('invited-$i'),
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(child: Text(f.name, style: baloo(15, weight: 700))),
                  for (final s in Social.steps)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        f.steps.contains(s.n)
                            ? Icons.nightlight_round
                            : Icons.nightlight_outlined,
                        size: 20,
                        color: f.steps.contains(s.n)
                            ? Palette.moonGold
                            : Palette.textDim,
                        semanticLabel: f.steps.contains(s.n)
                            ? tr(s.label)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          if (next != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Txt(
                next.friends == 1
                    ? tr('First friend who stays a week: {0}', [tr(next.label)])
                    : tr('{0} friends who stay a week: {1}', [
                        next.friends,
                        tr(next.label),
                      ]),
                key: const Key('next-rung'),
                textAlign: TextAlign.center,
                style: baloo(14, weight: 700, color: Palette.moonGold),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepGifts extends StatelessWidget {
  const _StepGifts(this.step);

  final InviteStep step;

  @override
  Widget build(BuildContext context) {
    Widget line(String who, List<InlineSpan> gift) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${tr(who)} '),
          ...gift,
        ],
      ),
      textAlign: TextAlign.center,
      style: baloo(14, weight: 700, color: Palette.moonGold, height: 1.25),
    );
    List<InlineSpan> stars(int n) => [
      TextSpan(text: '$n '),
      iconSpan('cur_star'),
    ];
    if (step.lantern) {
      return line('Both:', [TextSpan(text: tr('a Kindred Lantern'))]);
    }
    if (step.friendStars == step.stars) return line('Both:', stars(step.stars));
    return Column(
      children: [
        line('You:', stars(step.stars)),
        line('They:', [
          TextSpan(text: tr('2x for {0} h', [step.friendBoostHours.toInt()])),
        ]),
      ],
    );
  }
}

class _Blocked extends ConsumerWidget {
  const _Blocked(this.who);

  final List<PlayerCard> who;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ExpansionTile(
    key: const Key('blocked'),
    tilePadding: EdgeInsets.zero,
    shape: const Border(),
    title: Txt(
      tr('Blocked players: {0}', [who.length]),
      style: baloo(14, color: Palette.textDim),
    ),
    children: [
      for (final b in who)
        Row(
          children: [
            Expanded(child: Text(b.name, style: baloo(15))),
            TextButton(
              key: Key('unblock-${b.uid}'),
              onPressed: () => ref.read(socialProvider.notifier).unblock(b.uid),
              child: const Txt('Unblock'),
            ),
          ],
        ),
    ],
  );
}
