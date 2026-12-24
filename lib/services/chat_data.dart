String _text(Object? v) => v is String ? v : '';
int _count(Object? v) => v is num && v.isFinite && v > 0 ? v.toInt() : 0;

/// The two rooms; there are no private messages.
enum ChatRoom { clan, global }

class ChatLine {
  const ChatLine({
    required this.id,
    required this.uid,
    required this.name,
    required this.avatar,
    required this.at,
    this.me = false,
    this.text = '',
    this.phrase = '',
    this.sticker = '',
  });

  final String id;
  final String uid;
  final String name;
  final String avatar;
  final DateTime at;
  final bool me;

  /// Exactly one of the three is filled.
  final String text;
  final String phrase;
  final String sticker;
}

/// A room as the server last showed it, or why it stays shut.
class ChatView {
  const ChatView({
    this.lines = const [],
    this.rules = false,
    this.young = false,
    this.mutedUntil,
    this.warned = false,
    this.gap = Duration.zero,
    this.shut,
  });

  final List<ChatLine> lines;
  final bool rules;
  final bool young;
  final DateTime? mutedUntil;

  /// One of the player's lines was taken away lately.
  final bool warned;
  final Duration gap;

  /// 'new', 'closed' or 'rules' (the rules and the age come first).
  final String? shut;

  static ChatView? fromJson(Object? raw) {
    if (raw is! Map) return null;
    if (raw['reason'] is String) return ChatView(shut: _text(raw['reason']));
    final msgs = raw['msgs'];
    if (msgs is! List) return null;
    final muted = _count(raw['mutedUntil']);
    return ChatView(
      lines: [
        for (final m in msgs)
          if (m is Map && _text(m['id']).isNotEmpty)
            ChatLine(
              id: _text(m['id']),
              uid: _text(m['uid']),
              name: _text(m['name']),
              avatar: _text(m['avatar']),
              at: DateTime.fromMillisecondsSinceEpoch(_count(m['at'])),
              me: m['me'] == true,
              text: _text(m['text']),
              phrase: _text(m['phrase']),
              sticker: _text(m['sticker']),
            ),
      ],
      rules: raw['rules'] == true,
      young: raw['young'] == true,
      mutedUntil: muted == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(muted),
      warned: raw['warned'] == true,
      gap: Duration(milliseconds: _count(raw['gap'])),
    );
  }
}
