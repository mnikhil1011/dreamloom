import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../config/balance.dart';
import '../config/growth.dart';
import '../config/roster.dart';
import '../config/stations.dart';
import '../game/engine/economy.dart';
import '../game/engine/growth.dart';
import '../game/engine/pipeline.dart';
import '../game/engine/unlocks.dart';
import '../game/model/game_state.dart';

/// Upgrades a save map from one schema version to the next.
typedef SaveMigration = Map<String, Object?> Function(Map<String, Object?>);

/// Migration from version N (the key) to N + 1. Every schema bump adds an
/// entry here and a fixture under test/fixtures/saves/.
final Map<int, SaveMigration> saveMigrations = {
  // v0: saves written before schemaVersion existed. Same shape as v1.
  0: (json) => {...json, 'schemaVersion': 1},
  // v1 -> v2: content depth (towns, shards, Moon Tree, cards, missions,
  // commissions, rare dreams, lucid moments, dream jar, events). New fields
  // default to empty; lifetime counters are seeded from what the save
  // already shows, so early achievements and missions don't start at 0.
  1: migrateV1ToV2,
  // v2 -> v3: the town is the game (well, looms, Post, keepers, districts,
  // research, map moments, lessons). See migrateV2ToV3.
  2: migrateV2ToV3,
  // v3 -> v4: the Town Level instead of the Dawn reset, builders, new
  // prices. See migrateV3ToV4.
  3: migrateV3ToV4,
};

/// Seeds the new v2 counters from a v1 save: every v1 night was in the
/// Village, the levels and helpers on the board were bought, and each
/// chest streak day was a chest claimed.
Map<String, Object?> migrateV1ToV2(Map<String, Object?> json) {
  final looms = [
    for (final l in json['looms'] is List ? json['looms'] as List : const [])
      if (l is Map) l,
  ];
  int n(Object? v) => readCount(v);
  final levels = looms.fold<int>(0, (sum, l) => sum + n(l['level']));
  final owned = looms.where((l) => n(l['level']) > 0).length;
  final best = looms.fold<int>(
    0,
    (m, l) => n(l['level']) > m ? n(l['level']) : m,
  );
  final helpers = looms.where((l) => l['hasHelper'] == true).length;
  final stats = json['stats'] is Map
      ? (json['stats'] as Map).cast<String, Object?>()
      : <String, Object?>{};
  return {
    ...json,
    'schemaVersion': 2,
    'town': 0,
    'stats': {
      ...stats,
      'levelsBought': levels,
      'helpersHired': helpers,
      'chestsClaimed': n(stats['bestChestStreak']),
      'townNights': [n(json['dawnCount']), 0, 0],
      'townBestOwned': [owned, 0, 0],
      'townBestLevel': [best, 0, 0],
    },
  };
}

/// Gives a v2 save the stations its progress has earned, so nobody loses
/// income: the well and the Post are fitted to keep up with every owned
/// loom, and if any loom had a helper the Well-keeper and Postmaster are
/// hired (so the night's automated income is at least what it was).
/// Dreams spun so far are seeded from the lifetime dreamlight, and every
/// unlock that progress meets is opened. Lessons for what the player
/// already knows (the looms, helpers, Dawn, the systems they have used)
/// count as seen.
Map<String, Object?> migrateV2ToV3(Map<String, Object?> json) {
  var s = GameState.fromJson({...json, 'schemaVersion': currentSchemaVersion});
  s = s.copyWith(stats: s.stats.copyWith(woven: s.totalEarned), porch: 0);
  final helpers = s.looms.any((l) => l.hasHelper);
  if (helpers || s.totalEarned > 0) {
    s = s
        .withStation(
          StationId.well,
          s.well.copyWith(keeper: helpers, keeperLevel: helpers ? 1 : 0),
        )
        .withStation(
          StationId.post,
          s.post.copyWith(
            level: 1,
            carriers: Stations.startCarriers,
            keeper: helpers,
            keeperLevel: helpers ? 1 : 0,
          ),
        );
    final fit = Pipeline.fitLevels(s);
    s = s
        .withStation(StationId.well, s.well.copyWith(level: fit.well))
        .withStation(StationId.post, s.post.copyWith(level: fit.post));
    s = s.withStation(
      StationId.well,
      s.well.copyWith(stock: Pipeline.wellCap(s)),
    );
  }
  s = UnlockRules.update(s);
  if (helpers) {
    s = s.copyWith(
      unlocked: {...s.unlocked, 'well_keeper', 'loom_helper', 'postmaster'},
    );
  }
  final known = <String>{
    'well',
    'loom',
    if (s.totalEarned > 0) ...['post', 'upgrades'],
    if (helpers) ...['well_keeper', 'loom_helper', 'postmaster'],
    if (s.dawnCount > 0) ...['moon_tree', 'gate'],
    if (s.cards.isNotEmpty) 'cards',
    if (s.collection.isNotEmpty) 'rare_dreams',
    if (s.stats.missionsDone > 0) 'missions',
    if (s.stats.commissionsDone > 0) 'commissions',
    if (s.town > 0 || s.dawnCount > 0) 'towns',
  };
  s = s.copyWith(seenLessons: {...s.seenLessons, ...known});
  return {...s.toJson(), 'schemaVersion': 3};
}

/// Town Levels came in place of the Dawn reset (1.9). Every building the
/// player ever had stands and stays open, and the Town Level comes from
/// what they built and how many Dawns they greeted. Prices and incomes are
/// new, so loom levels, dreamlight and moonstones are brought to what fits
/// that Town Level. A gift of gems and a letter from Luma come with it.
Map<String, Object?> migrateV3ToV4(Map<String, Object?> json) {
  final old = GameState.fromJson({
    ...json,
    'schemaVersion': currentSchemaVersion,
  });
  // The first twenty seconds are the same game as before.
  if (old.tutorialStep < GameState.tutorialDone && old.dawnCount == 0) {
    return old
        .copyWith(
          dreamlight: math.min(old.dreamlight, 100),
          stars: _withGift(old.stars),
        )
        .toJson();
  }
  final dawns = old.dawnCount;
  final had = [
    old.looms.where((l) => l.owned).length,
    ...old.stats.townBestOwned,
  ].reduce(math.max).clamp(1, old.looms.length);
  var s = old.copyWith(town: 0);
  // The numbers of the old town's twist mean nothing in the Village.
  final stands = Roster.all
      .where((b) => Roster.loomOf(b.id) < 0 && GrowthRules.isBuilt(s, b.id))
      .length;
  final level = dawns > 0
      ? math.min(40, (10 + 4 * math.log(1 + dawns) / math.ln2).floor())
      : math.min(12, 1 + ((had + stands) * 0.6).floor());
  final looms = [
    for (final (i, l) in old.looms.indexed)
      if (i >= had && !l.owned)
        const LoomState()
      else
        LoomState(
          level: l.level.clamp(
            TownLevels.usualLoom(level, Balance.looms[i].townLevel),
            TownLevels.usualLoom(level, Balance.looms[i].townLevel) + 15,
          ),
          // A loom ahead of its new Town Level comes with its helper: at
          // the new prices the player could not hire one for years, and the
          // loom would stand still with most of the town's income in it.
          hasHelper:
              l.hasHelper || dawns > 0 || Balance.looms[i].townLevel > level,
        ),
  ];
  s = s.copyWith(
    looms: looms,
    moonstones: (8 * math.log(1 + old.moonstones) / math.ln10).round(),
    stars: _withGift(old.stars),
    commissions: const [],
    missions: const MissionBoard(),
    porch: 0,
    offers: old.offers.copyWith(open: const []),
    venues: old.venues.copyWith(goal: -1, mark: 0),
    growth: GrowthState(
      town: level.toDouble(),
      builders: level >= Builders.freeThirdAt ? 3 : Builders.start,
      built: had + stands,
      letter: true,
    ),
    seenLessons: {...old.seenLessons, 'builders'},
  );
  final fit = Pipeline.fitLevels(s);
  s = s
      .withStation(
        StationId.well,
        s.well.copyWith(
          level: math.max(1, fit.well),
          keeper: s.well.keeper || dawns > 0,
          keeperLevel: math.max(s.well.keeperLevel, dawns > 0 ? 1 : 0),
        ),
      )
      .withStation(
        StationId.post,
        s.post.copyWith(
          level: math.max(1, fit.post),
          keeper: s.post.keeper || dawns > 0,
          keeperLevel: math.max(s.post.keeperLevel, dawns > 0 ? 1 : 0),
        ),
      );
  s = s.withStation(
    StationId.well,
    s.well.copyWith(stock: Pipeline.wellCap(s)),
  );
  s = UnlockRules.update(s);
  // A purse for an evening's shopping at the new prices.
  s = s.copyWith(
    dreamlight: math.min(
      old.dreamlight,
      Economy.potentialIncome(s, boosted: false) * 1800,
    ),
  );
  return s.toJson();
}

int _withGift(int gems) => math.min(gems, 0x7fffffffffff) + Balance.startGems;

/// Brings any older save up to [currentSchemaVersion]. Saves from a newer
/// build are read as-is; unknown fields are ignored by [GameState.fromJson].
Map<String, Object?> migrateSave(Map<String, Object?> json) {
  final raw = json['schemaVersion'];
  if (raw is num && !raw.isFinite) {
    throw FormatException('Bad save schema version $raw');
  }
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
  final s = GameState.fromJson(migrateSave(decoded.cast<String, Object?>()));
  // The first loom stands from the start. A damaged save without it could
  // never earn again. One that went into a landmark left its plot empty, and
  // the next one there is built like any other.
  final first = s.looms.first;
  return first.owned || first.rank > 0
      ? s
      : s.withLoom(0, first.copyWith(level: 1));
}

String encodeSave(GameState s) => jsonEncode(s.toJson());

enum SaveSource { main, temp, backup, cloud, none }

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
