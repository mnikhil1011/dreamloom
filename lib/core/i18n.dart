/// The game's text in the player's language.
///
/// English is written in the code and doubles as the key: every text a
/// player can read is listed in assets/i18n/en.json (tool/i18n.dart keeps
/// it complete, and a test checks it). A translation is a copy of that
/// file with the right-hand sides translated; {0}, {1}... stand for the
/// numbers and names the game fills in, in any order.
///
/// Plain Dart, because the game engine and the tools use it too.
library;

abstract final class I18n {
  /// Languages the game ships, by code. A new one needs its file in
  /// assets/i18n and a line here.
  static const Map<String, String> languages = {'en': 'English'};

  static String asset(String language) => 'assets/i18n/$language.json';

  static Map<String, String> _table = const {};
  static String _language = 'en';

  static String get language => _language;

  /// Called when the language changes, so the app redraws.
  static final Set<void Function()> listeners = {};

  /// A name inside a sentence, also when the sentence wants it in lower
  /// case ("flying dreams").
  static String _word(String text) {
    if (_table.isEmpty) return text;
    final found = _table[text] ?? _lower[text];
    return found ?? text;
  }

  /// "Busy hands IV": the ladder's name, with its own numeral.
  static String? _rung(String text) {
    if (_table.isEmpty) return null;
    final m = _numeral.firstMatch(text);
    if (m == null) return null;
    final name = _table[text.substring(0, m.start)];
    return name == null ? null : '$name${m[0]}';
  }

  static final RegExp _numeral = RegExp(r' [IVX]+$');

  static Map<String, String> _lower = const {};

  static void use(String language, Map<String, String> table) {
    if (language == _language && _same(table)) return;
    _language = language;
    _table = table;
    _lower = {for (final e in table.entries) e.key.toLowerCase(): e.value};
    for (final l in listeners.toList()) {
      l();
    }
  }

  static bool _same(Map<String, String> table) =>
      table.length == _table.length &&
      table.entries.every((e) => _table[e.key] == e.value);

  /// The language to use: the player's [choice] ('' follows the phone),
  /// else the first of the phone's [phone] languages the game has, else
  /// English.
  static String pick(String choice, Iterable<String> phone) {
    if (languages.containsKey(choice)) return choice;
    return phone.firstWhere(languages.containsKey, orElse: () => 'en');
  }
}

final RegExp _slot = RegExp(r'\{(\d+)\}');

/// [text] in the player's language, with {0}, {1}... filled from [args].
/// Names given as arguments are translated too. Text with no translation
/// comes back as it is, so translating twice does no harm.
String tr(String text, [List<Object?> args = const []]) {
  final found = I18n._table[text] ?? I18n._rung(text) ?? text;
  if (args.isEmpty) return found;
  return found.replaceAllMapped(_slot, (m) {
    final i = int.parse(m[1]!);
    if (i >= args.length) return m[0]!;
    final a = args[i];
    return a is String ? I18n._word(a) : '$a';
  });
}

/// "1 gem", "5 gems".
String gemWords(int n) => n == 1 ? tr('1 gem') : tr('{0} gems', [n]);

/// [tr] for text that may be missing.
String? trn(String? text) => text == null ? null : tr(text);
