import 'dart:convert';
import 'dart:io';

import '../game/model/game_state.dart';

/// Upgrades a save map from one schema version to the next.
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// Migration from version N (the key) to N + 1. Every schema bump adds an
/// entry here and a fixture under test/fixtures/saves/.
final Map<int, SaveMigration> saveMigrations = {
  // v0: saves written before schemaVersion existed. Same shape as v1.
  0: (json) => {...json, 'schemaVersion': 1},
};

/// Brings any older save up to [currentSchemaVersion]. Saves from a newer
/// build are read as-is; unknown fields are ignored by [GameState.fromJson].
Map<String, Object?> migrateSave(Map<String, Object?> json) {
  final raw = json['schemaVersion'];
  var version = raw is num ? raw.toInt() : 0;
  var out = json;
  while (version < currentSchemaVersion) {
    final step = saveMigrations[version];
    if (step == null) {
      throw FormatException('No save migration from version $version');
    }
    out = step(out);
    version++;
  }
  return out;
}

/// Parses save text into a [GameState], migrating older formats.
GameState decodeSave(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! Map) throw const FormatException('Save is not an object');
  return GameState.fromJson(migrateSave(decoded.cast<String, Object?>()));
}

String encodeSave(GameState s) => jsonEncode(s.toJson());

enum SaveSource { main, temp, backup, none }

class LoadResult {
  const LoadResult(this.state, this.source, {this.errors = const []});

  /// Null when there was no save at all (a new player).
  final GameState? state;
  final SaveSource source;

  /// Problems met on the way (e.g. a corrupt main file); reported to
  /// Crashlytics as non-fatal errors by the caller.
  final List<Object> errors;
}

abstract interface class SaveService {
  Future<LoadResult> load();
  Future<void> save(GameState state);
  Future<void> deleteAll();
}

/// Saves to a JSON file with safe writes: write a temp file, move the old
/// save to a backup, then rename the temp file over the main one. If the
/// main file is unreadable the backup is loaded.
class FileSaveService implements SaveService {
  FileSaveService(this._directory);

  /// Resolves the folder lazily (path_provider in the app, a temp dir in
  /// tests).
  final Future<Directory> Function() _directory;

  static const fileName = 'save.json';

  Future<File> _file(String suffix) async =>
      File('${(await _directory()).path}/$fileName$suffix');

  Future<void> _pending = Future.value();

  @override
  Future<void> save(GameState state) {
    // Serialise writes so two saves never interleave.
    // The returned future reports this write's error; the queue itself
    // carries on so a failed write never blocks later ones.
    final text = encodeSave(state);
    final result = _pending.then((_) => _write(text));
    _pending = result.catchError((Object _) {});
    return result;
  }

  Future<void> _write(String text) async {
    final main = await _file('');
    final tmp = await _file('.tmp');
    final bak = await _file('.bak');
    await main.parent.create(recursive: true);
    await tmp.writeAsString(text, flush: true);
    if (await main.exists()) {
      await main.rename(bak.path);
    }
    await tmp.rename(main.path);
  }

  @override
  Future<LoadResult> load() async {
    await _pending;
    final errors = <Object>[];
    for (final (suffix, source) in [
      ('', SaveSource.main),
      ('.tmp', SaveSource.temp),
      ('.bak', SaveSource.backup),
    ]) {
      final file = await _file(suffix);
      if (!await file.exists()) continue;
      try {
        final state = decodeSave(await file.readAsString());
        return LoadResult(state, source, errors: errors);
      } catch (e) {
        errors.add(SaveCorruptError(source, e));
      }
    }
    return LoadResult(null, SaveSource.none, errors: errors);
  }

  @override
  Future<void> deleteAll() async {
    await _pending;
    for (final suffix in ['', '.tmp', '.bak']) {
      final f = await _file(suffix);
      if (await f.exists()) await f.delete();
    }
  }
}

class SaveCorruptError implements Exception {
  SaveCorruptError(this.source, this.cause);

  final SaveSource source;
  final Object cause;

  @override
  String toString() => 'Save file ${source.name} unreadable: $cause';
}

/// In-memory save for widget tests.
class MemorySaveService implements SaveService {
  MemorySaveService([this.text]);

  String? text;
  int saves = 0;

  @override
  Future<LoadResult> load() async {
    final t = text;
    if (t == null) return const LoadResult(null, SaveSource.none);
    return LoadResult(decodeSave(t), SaveSource.main);
  }

  @override
  Future<void> save(GameState state) async {
    text = encodeSave(state);
    saves++;
  }

  @override
  Future<void> deleteAll() async => text = null;
}
