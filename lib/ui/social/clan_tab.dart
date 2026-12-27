import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/social_controller.dart';
import '../../app/theme.dart';
import '../../config/social.dart';
import '../../game/engine/social.dart';
import '../../services/club_data.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'notify_me.dart';
import 'player_look.dart';
import 'player_profile.dart';
import 'safety.dart';

/// A clan's sign.
class ClanEmblem extends StatelessWidget {
  const ClanEmblem(this.e, {super.key, this.size = 56});

  final Emblem e;
  final double size;

  static const List<IconData> shapes = [
    Icons.nightlight_round,
    Icons.waves_rounded,
    Icons.star_rounded,
    Icons.favorite_rounded,
    Icons.local_florist_rounded,
    Icons.pets_rounded,
    Icons.cloud_rounded,
    Icons.auto_awesome_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final back = Color(Social.emblemColors[e.back]);
    final front = Color(Social.emblemColors[e.color]);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [back, Color.lerp(back, Palette.skyTop, 0.55)!],
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(size * 0.22),
          bottom: Radius.circular(size * 0.5),
        ),
        border: Border.all(color: Palette.windowGlow, width: size * 0.05),
      ),
      child: Icon(
        shapes[e.shape],
        size: size * 0.56,
        color: front,
        shadows: const [Shadow(blurRadius: 4, color: Color(0x99000000))],
      ),
    );
  }
}

/// The clan, or the way into one.
class ClanTab extends ConsumerWidget {
  const ClanTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(socialProvider);
    final clan = s.clan;
    if (clan != null) return _Inside(clan, s);
    if (s.clanKnown) return const _FindClan();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Txt(
        'Looking for clans…',
        textAlign: TextAlign.center,
        style: baloo(15, weight: 700),
      ),
    );
  }
}

// ------------------------------------------------------------ without one

class _FindClan extends ConsumerStatefulWidget {
  const _FindClan();

  @override
  ConsumerState<_FindClan> createState() => _FindClanState();
}

class _FindClanState extends ConsumerState<_FindClan> {
  final _words = TextEditingController();
  Timer? _wait;
  List<ClanLine>? _clans;

  @override
  void initState() {
    super.initState();
    unawaited(_look());
  }

  @override
  void dispose() {
    _wait?.cancel();
    _words.dispose();
    super.dispose();
  }

  Future<void> _look() async {
    final words = _words.text;
    final found = await ref.read(socialProvider.notifier).findClans(words);
    if (mounted && words == _words.text) setState(() => _clans = found);
  }

  Future<void> _try(Future<String?> Function() join) async {
    final why = await join();
    if (why != null && mounted) ref.read(gameProvider.notifier).say(why);
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(socialProvider.notifier);
    final busy = ref.watch(
      socialProvider.select((s) => s.busy.contains('clan')),
    );
    return Column(
      key: const Key('find-clan'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileCard(
          lit: true,
          child: Column(
            children: [
              const IslandPic('menu_friends', height: 70),
              Txt(
                'Thirty dreamers, one chest that everybody fills.',
                textAlign: TextAlign.center,
                style: baloo(15, weight: 700),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 6,
                children: [
                  PopButton(
                    key: const Key('quick-join'),
                    onPressed: busy ? null : () => _try(c.quickJoin),
                    child: const Txt('Join one now'),
                  ),
                  TextButton(
                    key: const Key('make-clan'),
                    onPressed: () => showGameDialog<void>(
                      context,
                      (_) => const _ClanForm(null),
                    ),
                    child: const Txt('Start your own'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('clan-search'),
          controller: _words,
          style: baloo(15),
          decoration: InputDecoration(
            hintText: tr('Find a clan by name'),
            prefixIcon: const Icon(Icons.search_rounded),
          ),
          onChanged: (_) {
            _wait?.cancel();
            _wait = Timer(const Duration(milliseconds: 400), _look);
          },
        ),
        for (final l in _clans ?? const <ClanLine>[])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TileCard(
              accent: Color(Social.emblemColors[l.emblem.back]),
              child: Row(
                children: [
                  Column(
                    children: [
                      ClanEmblem(l.emblem, size: 48),
                      if (!l.official)
                        IconButton(
                          key: Key('report-${l.id}'),
                          tooltip: tr('Report {0}', [l.name]),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () =>
                              reportDialog(context, ref, {'clan': l.id}),
                          icon: const Icon(
                            Icons.flag_rounded,
                            size: 18,
                            color: Palette.textDim,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.name,
                          style: baloo(16, weight: 800, height: 1.15),
                        ),
                        Txt(
                          tr('Level {0} · {1} of {2}', [
                            l.level,
                            l.count,
                            Social.clanMembers,
                          ]),
                          style: baloo(14, color: Palette.moonGold),
                        ),
                        if (l.about.isNotEmpty)
                          l.official
                              ? Txt(
                                  'Luma keeps a warm place for everyone.',
                                  style: baloo(14, color: Palette.textDim),
                                )
                              : Text(
                                  l.about,
                                  style: baloo(14, color: Palette.textDim),
                                ),
                        if (l.minDawns > 0)
                          Txt(
                            tr('From Town Level {0}', [l.minDawns]),
                            style: baloo(14, color: Palette.textDim),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (l.kind != ClanKind.closed)
                    PopButton(
                      key: Key('join-${l.id}'),
                      minWidth: 60,
                      semanticLabel: tr('Join {0}', [l.name]),
                      onPressed: busy
                          ? null
                          : () => _try(() => c.joinClan(l.id)),
                      child: Txt(l.kind == ClanKind.ask ? 'Ask' : 'Join'),
                    )
                  else
                    const Icon(Icons.lock_rounded, color: Palette.textDim),
                ],
              ),
            ),
          ),
        if (_clans != null && _clans!.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Txt(
              'No clan by that name. Start it!',
              key: const Key('no-clans'),
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
          ),
      ],
    );
  }
}

/// Starts a clan, or changes the player's own.
class _ClanForm extends ConsumerStatefulWidget {
  const _ClanForm(this.clan);

  final ClanInfo? clan;

  @override
  ConsumerState<_ClanForm> createState() => _ClanFormState();
}

class _ClanFormState extends ConsumerState<_ClanForm> {
  final _name = TextEditingController();
  late final _about = TextEditingController(text: widget.clan?.about);
  late Emblem _emblem = widget.clan?.emblem ?? const Emblem(0, 4, 3);
  late ClanKind _kind = widget.clan?.kind ?? ClanKind.open;
  late int _dawns = widget.clan?.minDawns ?? 0;
  String? _problem;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!await readyToWrite(context, ref) || !mounted) return;
    setState(() {
      _saving = true;
      _problem = null;
    });
    final why = await ref
        .read(socialProvider.notifier)
        .saveClan(
          name: widget.clan == null ? _name.text : null,
          about: _about.text,
          emblem: _emblem,
          kind: _kind,
          minDawns: _dawns,
        );
    if (!mounted) return;
    if (why == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _problem = why;
      });
    }
  }

  Widget _pick(
    String key,
    String label,
    bool chosen,
    VoidCallback tap,
    Widget child,
  ) => Semantics(
    button: true,
    selected: chosen,
    label: label,
    excludeSemantics: true,
    child: InkResponse(
      key: Key(key),
      radius: 24,
      onTap: tap,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x26FFFFFF),
              border: Border.all(
                width: 3,
                color: chosen ? Palette.moonGold : Colors.transparent,
              ),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );

  Widget _colors(String key, String words, int now, ValueChanged<int> pick) =>
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final (i, color) in Social.emblemColors.indexed)
            _pick(
              '$key-$i',
              tr(words, [i + 1]),
              i == now,
              () => setState(() => pick(i)),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(color),
                ),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) => GameDialog(
    title: widget.clan == null ? 'Your clan' : widget.clan!.name,
    centreActions: true,
    content: Column(
      key: const Key('clan-form'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ClanEmblem(_emblem, size: 84),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final (i, icon) in ClanEmblem.shapes.indexed)
              _pick(
                'shape-$i',
                tr('Shape {0}', [i + 1]),
                i == _emblem.shape,
                () => setState(
                  () => _emblem = Emblem(i, _emblem.color, _emblem.back),
                ),
                Icon(icon, size: 22, color: Palette.text),
              ),
          ],
        ),
        _colors(
          'front',
          'Shape colour {0}',
          _emblem.color,
          (i) => _emblem = Emblem(_emblem.shape, i, _emblem.back),
        ),
        _colors(
          'back',
          'Background colour {0}',
          _emblem.back,
          (i) => _emblem = Emblem(_emblem.shape, _emblem.color, i),
        ),
        if (widget.clan == null)
          TextField(
            key: const Key('clan-name'),
            controller: _name,
            textAlign: TextAlign.center,
            style: baloo(17, weight: 800),
            inputFormatters: [LengthLimitingTextInputFormatter(Social.nameMax)],
            decoration: InputDecoration(hintText: tr('Name of the clan')),
          ),
        TextField(
          key: const Key('clan-about'),
          controller: _about,
          textAlign: TextAlign.center,
          minLines: 1,
          maxLines: 3,
          style: baloo(15),
          inputFormatters: [LengthLimitingTextInputFormatter(Social.aboutMax)],
          decoration: InputDecoration(hintText: tr('A few words about it')),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: [
            for (final (k, name) in const [
              (ClanKind.open, 'Anyone joins'),
              (ClanKind.ask, 'They ask first'),
              (ClanKind.closed, 'Closed'),
            ])
              ChoiceChip(
                key: Key('kind-${k.name}'),
                label: Txt(name, style: baloo(14, weight: 700)),
                selected: _kind == k,
                onSelected: (_) => setState(() => _kind = k),
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              key: const Key('dawns-less'),
              tooltip: tr('Lower level'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _dawns == 0
                  ? null
                  : () => setState(() => _dawns = math.max(0, _dawns - 5)),
              icon: const Icon(Icons.remove_circle_rounded),
            ),
            Flexible(
              child: Txt(
                _dawns == 0
                    ? 'New players welcome'
                    : tr('From Town Level {0}', [_dawns]),
                textAlign: TextAlign.center,
                style: baloo(14, weight: 700),
              ),
            ),
            IconButton(
              key: const Key('dawns-more'),
              tooltip: tr('Higher level'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _dawns >= 60
                  ? null
                  : () => setState(() => _dawns = math.min(60, _dawns + 5)),
              icon: const Icon(Icons.add_circle_rounded),
            ),
          ],
        ),
        if (_problem != null)
          Txt(
            _problem!,
            key: const Key('clan-problem'),
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.danger),
          ),
      ],
    ),
    actions: [
      PopButton(
        key: const Key('save-clan'),
        onPressed: _saving ? null : _save,
        child: Txt(widget.clan == null ? 'Start the clan' : 'Save'),
      ),
    ],
  );
}

// ----------------------------------------------------------------- inside

class _Inside extends ConsumerWidget {
  const _Inside(this.clan, this.s);

  final ClanInfo clan;
  final SocialModel s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final me = s.me?.uid ?? '';
    final busy = s.busy.contains('clan');
    final last = clan.last;
    return Column(
      key: const Key('clan'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(clan),
        if (last != null && last.canOpen(me, last: true))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TileCard(
              lit: true,
              child: Row(
                children: [
                  const IslandPic('menu_gift', height: 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Txt(
                      'Last week’s chest waits for you',
                      style: baloo(15, weight: 800),
                    ),
                  ),
                  _Open(busy: busy, last: true),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        _Chest(clan.chest, me: me, busy: busy),
        for (final a in clan.asking)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TileCard(
              lit: true,
              accent: Palette.aurora[1],
              child: Row(
                children: [
                  PlayerFace(a.avatar, size: 44),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.name, style: baloo(15, weight: 800)),
                        Txt(
                          'wants to join',
                          style: baloo(14, color: Palette.textDim),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: Key('clan-no-${a.uid}'),
                    tooltip: tr('No thanks, {0}', [a.name]),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: busy
                        ? null
                        : () => c.clanAnswer(a.uid, yes: false),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Palette.textDim,
                    ),
                  ),
                  PopButton(
                    key: Key('clan-yes-${a.uid}'),
                    minWidth: 56,
                    semanticLabel: tr('Let {0} in', [a.name]),
                    onPressed: busy
                        ? null
                        : () => c.clanAnswer(a.uid, yes: true),
                    child: const Txt('Yes!'),
                  ),
                ],
              ),
            ),
          ),
        _HelpCard(clan.help, me: me, busy: busy),
        const NotifyMe('Tell me when the clan needs me'),
        TileHeading(
          'Members',
          trailing: Txt(
            '${clan.members.length}/${Social.clanMembers}',
            style: baloo(14, color: Palette.textDim),
          ),
        ),
        TileGrid(
          tile: 104,
          children: [
            for (final m in clan.members)
              PicTile(
                tapKey: Key('member-${m.card.uid}'),
                onTap: m.card.uid == me || m.card.name.isEmpty
                    ? null
                    : () => showGameDialog<void>(
                        context,
                        (_) => PlayerProfile(m.card, extra: _choices(m)),
                      ),
                accent: PlayerFace.colorOf(m.card.avatar),
                picture: PlayerFace(
                  m.card.avatar,
                  size: 56,
                  frame: m.card.frame,
                ),
                height: 58,
                name: m.card.name.isEmpty ? 'A dreamer' : m.card.name,
                line: tr('{0} points', [m.points]),
                corner: switch (m.role) {
                  ClanRole.leader => Icon(
                    Icons.workspace_premium_rounded,
                    color: Palette.moonGold,
                    semanticLabel: tr('Leader'),
                  ),
                  ClanRole.co => Icon(
                    Icons.shield_rounded,
                    color: const Color(0xFFBFD0FF),
                    semanticLabel: tr('Co-leader'),
                  ),
                  ClanRole.member => null,
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  List<Widget> _choices(ClanMember m) => [
    if (clan.role == ClanRole.leader)
      _Choice(
        const Key('role'),
        m.role == ClanRole.co ? 'Make a member again' : 'Make co-leader',
        (c) => c.clanRole(
          m.card.uid,
          m.role == ClanRole.co ? ClanRole.member : ClanRole.co,
        ),
      ),
    if (clan.role == ClanRole.leader)
      _Choice(
        const Key('hand-over'),
        'Make leader',
        (c) => c.clanRole(m.card.uid, ClanRole.leader),
        ask: tr('Hand the clan to {0}?', [m.card.name]),
        line: 'You become a co-leader.',
      ),
    if (clan.role == ClanRole.leader ||
        (clan.role == ClanRole.co && m.role == ClanRole.member))
      _Choice(
        const Key('send-away'),
        'Send out of the clan',
        (c) => c.clanRemove(m.card.uid),
        ask: tr('Send {0} out of the clan?', [m.card.name]),
        line: 'They can join another clan at once.',
      ),
  ];
}

/// Asks "sure?", for the things that can't be taken back.
Future<bool> _sure(
  BuildContext context,
  String title,
  String line,
  String yes,
) async =>
    await showGameDialog<bool>(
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
    ) ??
    false;

class _Choice extends ConsumerWidget {
  const _Choice(Key key, this.words, this.act, {this.ask, this.line})
    : super(key: key);

  final String words;
  final Future<void> Function(SocialController) act;
  final String? ask;
  final String? line;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () async {
      final c = ref.read(socialProvider.notifier);
      if (ask != null && !await _sure(context, ask!, line!, 'Yes')) return;
      if (!context.mounted) return;
      Navigator.pop(context);
      await act(c);
    },
    child: Txt(words),
  );
}

class _Header extends ConsumerWidget {
  const _Header(this.clan);

  final ClanInfo clan;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TileCard(
    accent: Color(Social.emblemColors[clan.emblem.back]),
    child: Row(
      children: [
        ClanEmblem(clan.emblem, size: 64),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                clan.name,
                key: const Key('clan-title'),
                style: baloo(19, weight: 800, height: 1.15),
              ),
              if (clan.official)
                Txt(
                  'Luma keeps a warm place for everyone.',
                  style: baloo(14, color: Palette.textDim),
                )
              else if (clan.about.isNotEmpty)
                Text(clan.about, style: baloo(14, color: Palette.textDim)),
              const SizedBox(height: 4),
              Txt(
                clan.level > 0
                    ? tr('Level {0}: more while you are away', [clan.level])
                    : tr('Level {0}', [clan.level]),
                key: const Key('clan-level'),
                style: baloo(14, weight: 700, color: Palette.moonGold),
              ),
              if (clan.next case final next?) ...[
                const SizedBox(height: 3),
                Semantics(
                  label: tr('{0} of {1} chests to the next level', [
                    clan.xp,
                    next,
                  ]),
                  child: SoftBar(value: clan.xp / next, height: 7),
                ),
              ],
            ],
          ),
        ),
        Column(
          children: [
            if (clan.role == ClanRole.leader)
              IconButton(
                key: const Key('edit-clan'),
                tooltip: tr('Change the clan'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () =>
                    showGameDialog<void>(context, (_) => _ClanForm(clan)),
                icon: const Icon(Icons.edit_rounded, color: Palette.windowGlow),
              )
            else if (!clan.official)
              IconButton(
                key: const Key('report-clan'),
                tooltip: tr('Report {0}', [clan.name]),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => reportDialog(context, ref, {'clan': clan.id}),
                icon: const Icon(Icons.flag_rounded, color: Palette.textDim),
              ),
            IconButton(
              key: const Key('leave-clan'),
              tooltip: tr('Leave the clan'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () async {
                final c = ref.read(socialProvider.notifier);
                if (await _sure(
                  context,
                  tr('Leave {0}?', [clan.name]),
                  'In a new clan you fill the chest from next week on.',
                  'Leave',
                )) {
                  await c.leaveClan();
                }
              },
              icon: const Icon(Icons.logout_rounded, color: Palette.textDim),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Open extends ConsumerWidget {
  const _Open({required this.busy, this.last = false});

  final bool busy;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopButton(
    key: Key(last ? 'open-last' : 'open-chest'),
    minWidth: 60,
    onPressed: busy
        ? null
        : () async {
            final box = context.findRenderObject()! as RenderBox;
            final at = box.localToGlobal(box.size.center(Offset.zero));
            final root = Navigator.of(context).context;
            await ref.read(socialProvider.notifier).openChest(last: last);
            if (root.mounted) flyToCounter(root, icon: 'cur_star', from: at);
          },
    child: const Txt('Open!'),
  );
}

/// The week's chest: a bar with three gifts along it.
class _Chest extends StatelessWidget {
  const _Chest(this.chest, {required this.me, required this.busy});

  final ClanChest chest;
  final String me;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final end = chest.goals.lastOrNull ?? 1;
    final next = chest.goals.where((g) => g > chest.points).firstOrNull;
    return TileCard(
      key: const Key('clan-chest'),
      lit: chest.canOpen(me),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt('Clan chest', style: baloo(17, weight: 800)),
                    Txt(
                      chest.mine == 0
                          ? 'League points fill it. One is enough to open it.'
                          : next == null
                          ? 'Filled to the top!'
                          : tr('{0} more points to the next gift', [
                              next - chest.points,
                            ]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              if (chest.canOpen(me)) _Open(busy: busy),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, goal) in chest.goals.indexed)
                Expanded(
                  flex: goal - (i == 0 ? 0 : chest.goals[i - 1]) + end ~/ 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Semantics(
                        label: tr('Gift {0}: {1} gems at {2} points', [
                          i + 1,
                          Social.chestStars[i],
                          goal,
                        ]),
                        excludeSemantics: true,
                        child: Column(
                          children: [
                            Badge(
                              isLabelVisible: chest.taken.contains(i + 1),
                              backgroundColor: Palette.moonGold,
                              padding: EdgeInsets.zero,
                              label: const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Palette.skyTop,
                              ),
                              child: Opacity(
                                opacity: chest.tiers > i ? 1 : 0.4,
                                child: IslandPic(
                                  'menu_gift',
                                  height: 26 + 6.0 * i,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const GameIcon('cur_star', size: 15),
                                Txt(
                                  '${Social.chestStars[i]}',
                                  style: baloo(14, weight: 800),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: SoftBar(
                          height: 10,
                          value:
                              (chest.points -
                                  (i == 0 ? 0 : chest.goals[i - 1])) /
                              (goal - (i == 0 ? 0 : chest.goals[i - 1])),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Island materials to give and to ask for.
class _HelpCard extends ConsumerWidget {
  const _HelpCard(this.help, {required this.me, required this.busy});

  final List<ClanHelp> help;
  final String me;
  final bool busy;

  static Widget picture(String item, double size) => switch (item) {
    'fruit' => GameIcon('cur_starfruit', size: size),
    'sand' => GameIcon('cur_sleep_sand', size: size),
    _ => IslandPic('pearl_0', height: size),
  };

  static String name(String item) => switch (item) {
    'fruit' => 'starfruit',
    'sand' => 'sleep sand',
    _ => 'pearls',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(socialProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game));
    if (g == null) return const SizedBox.shrink();
    final can = [
      for (final m in SocialRules.materials)
        if (SocialRules.has(g, m) != null) m,
    ];
    final mine = help.where((h) => h.uid == me).firstOrNull;
    final theirs = [
      for (final h in help)
        if (h.uid != me) h,
    ];
    if (can.isEmpty && theirs.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('clan-help'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TileHeading('Lend a hand'),
        for (final h in theirs)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: TileCard(
              child: Row(
                children: [
                  picture(h.item, 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Txt(
                          tr('{0} needs {1}', [h.name, tr(name(h.item))]),
                          style: baloo(14, weight: 700, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        SoftBar(
                          value: h.need == 0 ? 0 : h.got / h.need,
                          height: 8,
                        ),
                        Txt(
                          '${h.got}/${h.need}',
                          style: baloo(14, color: Palette.textDim),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (h.gave >= 2)
                    const DoneTick()
                  else
                    PopButton(
                      key: Key('give-${h.id}'),
                      minWidth: 60,
                      semanticLabel: tr('Give {0} one', [h.name]),
                      onPressed: busy || (SocialRules.has(g, h.item) ?? 0) < 1
                          ? null
                          : () => c.giveHelp(h),
                      child: const Txt('Give 1'),
                    ),
                ],
              ),
            ),
          ),
        if (mine != null)
          TileCard(
            child: Row(
              children: [
                picture(mine.item, 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Txt(
                    tr('You asked for {0}: {1} of {2}', [
                      tr(name(mine.item)),
                      mine.got,
                      mine.need,
                    ]),
                    key: const Key('my-help'),
                    style: baloo(14, weight: 700),
                  ),
                ),
              ],
            ),
          )
        else if (can.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Txt('Ask for', style: baloo(14, color: Palette.textDim)),
              for (final m in can)
                Semantics(
                  button: true,
                  label: tr('Ask for {0}', [tr(name(m))]),
                  excludeSemantics: true,
                  child: InkResponse(
                    key: Key('ask-$m'),
                    radius: 26,
                    onTap: busy ? null : () => c.askHelp(m),
                    child: SizedBox.square(
                      dimension: 52,
                      child: Center(child: picture(m, 38)),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
