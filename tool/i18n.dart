// Keeps assets/i18n/en.json complete: every text a player can read.
//
//   dart run tool/i18n.dart          writes assets/i18n/en.json
//   dart run tool/i18n.dart hi.json  lists what a translation still lacks
//
// It reads the code itself: texts are plain strings (shown through Txt or
// tr, lib/core/i18n.dart) and tr('... {0} ...', [...]) templates. It would
// rather list a string too many than miss one. test/i18n_test.dart fails
// when the file is out of date.

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:dreamloom/config/dawn_ranks.dart';
import 'package:dreamloom/config/towns.dart';

const String englishFile = 'assets/i18n/en.json';

/// Texts put together by code from other texts.
Iterable<String> builtTexts() => [
  for (final l in Towns.allLooms) l.title,
  for (var r = 0; r < DawnRanks.names.length; r++) DawnRanks.name(r),
];

/// Calls whose strings no player reads.
const _notShown = {
  'Key',
  'ValueKey',
  'ObjectKey',
  'GlobalKey',
  'debugPrint',
  'print',
  'RegExp',
  'File',
  'logEvent',
  'recordError',
  'setUserProperty',
  'FormatException',
  'UnimplementedError',
  'StateError',
  'ArgumentError',
  'GameIcon',
  'startsWith',
  'endsWith',
};
const _notShownNames = {
  'fontFamily',
  'sprite',
  'debugLabel',
  'id',
  'icon',
  'key',
  'reason',
  'asset',
};

/// Folders with no player-facing text.
const _skipFiles = [
  '/services/real/',
  '/ui/world/sprite',
  '/ui/testers/',
  '/firebase',
];

/// The sorted texts of the whole game.
List<String> gameTexts([String root = 'lib']) {
  final out = <String>{...builtTexts()};
  for (final f in Directory(root).listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    if (_skipFiles.any(f.path.contains)) continue;
    parseString(content: f.readAsStringSync()).unit.accept(_Texts(out));
  }
  return out.toList()..sort();
}

String englishJson() =>
    '${const JsonEncoder.withIndent('  ').convert({for (final t in gameTexts()) t: t})}\n';

final _word = RegExp('[A-Za-z]{2,}');
final _title = RegExp(r'^\W*[A-Z][a-z]');

bool _readable(String t) {
  final bare = t.replaceAll(RegExp(r'\{\d+\}'), '');
  if (!_word.hasMatch(bare) || bare.contains('assets/')) return false;
  if (RegExp(r'\.(webp|png|ogg|wav|json|svg|flag)').hasMatch(bare)) {
    return false;
  }
  return bare.trim().contains(' ') || _title.hasMatch(bare);
}

class _Texts extends RecursiveAstVisitor<void> {
  _Texts(this.out);

  final Set<String> out;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (node.parent is! AdjacentStrings) _offer(node, node.value);
  }

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    final text = node.stringValue;
    if (text != null) {
      _offer(node, text);
    } else {
      super.visitAdjacentStrings(node);
    }
  }

  void _offer(AstNode node, String text) {
    final (shown, inTr) = _place(node);
    if (!shown || text.isEmpty) return;
    if (inTr ? _word.hasMatch(text) : _readable(text)) out.add(text);
  }

  static (bool shown, bool inTr) _place(AstNode node) {
    var child = node;
    var direct = true;
    for (AstNode? p = node.parent; p != null; child = p, p = p.parent) {
      if (p is ArgumentList) {
        direct = false;
        final call = switch (p.parent) {
          final MethodInvocation m => m.methodName.name,
          final InstanceCreationExpression c => c.constructorName.toSource(),
          _ => '',
        };
        if (call == 'tr' || call == 'trn') return (true, true);
        if (_notShown.contains(call)) return (false, false);
      }
      if (direct &&
          p is NamedArgument &&
          _notShownNames.contains(p.name.lexeme)) {
        return (false, false);
      }
      if (p is Directive || p is Annotation || p is Assertion) {
        return (false, false);
      }
      if (p is ThrowExpression || p is IndexExpression) return (false, false);
      if (p is MapLiteralEntry && p.key == child) return (false, false);
      if (p is MethodDeclaration && p.name.lexeme == 'toString') {
        return (false, false);
      }
    }
    return (true, false);
  }
}

void main(List<String> args) {
  if (args.isEmpty) {
    File(englishFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(englishJson());
    stdout.writeln('$englishFile: ${gameTexts().length} texts');
    return;
  }
  final have =
      jsonDecode(File('assets/i18n/${args.first}').readAsStringSync()) as Map;
  final missing = gameTexts().where((t) => !have.containsKey(t)).toList();
  stdout.writeln('${args.first}: ${missing.length} texts to translate');
  missing.forEach(stdout.writeln);
}
