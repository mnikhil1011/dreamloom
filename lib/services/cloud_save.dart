import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/clock.dart';
import '../game/model/game_state.dart';
import 'save_service.dart';

/// A copy of the save kept in the player's account (Google Play Games
/// saved games). The save on the phone is always the source of truth for
/// play; the cloud copy is how progress follows the player to a new phone.
abstract interface class CloudSave {
  /// Whether cloud saves can work in this build (Play Games configured).
  Future<bool> available();

  /// Signs in. Silent unless [interactive], which may show Play's sign-in.
  Future<bool> signIn({bool interactive = false});

  /// The stored save, or null if there is none.
  Future<String?> load();

  /// Stores [data]. [progress] is shown by Play as the save's progress.
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  });
}

/// No cloud: tests and builds without Play Games.
class NoCloudSave implements CloudSave {
  const NoCloudSave();

  @override
  Future<bool> available() async => false;

  @override
  Future<bool> signIn({bool interactive = false}) async => false;

  @override
  Future<String?> load() async => null;

  @override
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  }) async => false;
}

/// An in-memory cloud for tests.
class FakeCloudSave implements CloudSave {
  FakeCloudSave({this.data, this.signedIn = true, this.isAvailable = true});

  String? data;
  bool signedIn;
  bool isAvailable;

  /// Makes the next calls fail, like a phone with no connection.
  bool offline = false;
  int uploads = 0;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<bool> signIn({bool interactive = false}) async {
    if (offline || !isAvailable) return false;
    if (interactive) signedIn = true;
    return signedIn;
  }

  @override
  Future<String?> load() async {
    if (offline) throw const SocketException('offline');
    return data;
  }

  @override
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  }) async {
    if (offline || !signedIn) return false;
    this.data = data;
    uploads++;
    return true;
  }
}

/// Play Games saved games, through the app's small Kotlin bridge.
class PlayGamesCloudSave implements CloudSave {
  PlayGamesCloudSave([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('com.dreamloom.idle/cloud');

  final MethodChannel _channel;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      debugPrint('cloud $method failed: ${e.code} ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> available() async => await _call<bool>('available') ?? false;

  @override
  Future<bool> signIn({bool interactive = false}) async =>
      await _call<bool>('signIn', {'interactive': interactive}) ?? false;

  @override
  Future<String?> load() => _call<String>('load');

  @override
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  }) async =>
      await _call<bool>('save', {
        'data': data,
        'description': description,
        'playedMs': playedMs,
        'progress': progress,
      }) ??
      false;
}

/// Saves on the phone first, then keeps a copy in the cloud.
///
/// - Every save is written locally; the cloud copy is refreshed at most
///   every [uploadEvery] (and right away on [flush]).
/// - On load, a cloud save that is further along than the phone's (more
///   dreamlight earned in total) wins: that is a new or reset phone.
/// - After the player deletes their save on purpose, the cloud copy is
///   ignored until the fresh game has been uploaded over it, so an old
///   town never comes back by surprise.
class CloudBackedSaveService implements SaveService {
  CloudBackedSaveService({
    required this.local,
    required this.cloud,
    required this.clock,
    required this.resetFlag,
    this.uploadEvery = const Duration(minutes: 2),
    this.timeout = const Duration(seconds: 6),
  });

  final SaveService local;
  final CloudSave cloud;
  final Clock clock;
  final ResetFlag resetFlag;
  final Duration uploadEvery;
  final Duration timeout;

  DateTime? _lastUpload;
  GameState? _latest;

  /// The last save that reached the cloud.
  GameState? _uploaded;
  Future<void>? _uploading;
  GameState? _uploadingState;

  /// Bumped by [deleteAll]. A save or upload of the old game that is still
  /// running when the player deletes their save must never land in the
  /// cloud as current, or clear the reset flag.
  int _generation = 0;

  /// When the cloud copy last succeeded, for the settings screen.
  DateTime? get lastUpload => _lastUpload;

  /// Where the last load came from, for the settings screen and analytics.
  bool loadedFromCloud = false;

  @override
  Future<LoadResult> load() async {
    final mine = await local.load();
    loadedFromCloud = false;
    if (await resetFlag.isSet()) return mine;
    try {
      if (!await cloud.signIn().timeout(timeout)) return mine;
      final text = await cloud.load().timeout(timeout);
      if (text == null) return mine;
      final theirs = decodeSave(text);
      final current = mine.state;
      if (current == null || isFurtherAlong(theirs, current)) {
        loadedFromCloud = true;
        // Keep it on the phone too, so the next start needs no network.
        await local.save(theirs);
        return LoadResult(theirs, SaveSource.cloud, errors: mine.errors);
      }
    } catch (e) {
      // No network, not signed in, or a damaged cloud copy: the phone's
      // save is fine on its own.
      debugPrint('cloud load skipped: $e');
    }
    return mine;
  }

  /// Whether [a] has more progress than [b].
  static bool isFurtherAlong(GameState a, GameState b) {
    if (a.totalEarned != b.totalEarned) return a.totalEarned > b.totalEarned;
    if (a.growth.town != b.growth.town) return a.growth.town > b.growth.town;
    return a.lastSeenMs > b.lastSeenMs;
  }

  @override
  Future<void> save(GameState state) async {
    final generation = _generation;
    await local.save(state);
    // Written before a Delete save that ran meanwhile: the old game.
    if (generation != _generation) return;
    _latest = state;
    if (_uploadDue) unawaited(_upload());
  }

  /// A clock moved backwards counts as due, or uploads would stop until
  /// the clock caught up again.
  bool get _uploadDue {
    final last = _lastUpload;
    if (last == null) return true;
    final since = clock.now().difference(last);
    return since.isNegative || since >= uploadEvery;
  }

  /// Uploads the latest save now (e.g. when the app goes to the
  /// background, or from Settings). True when the cloud has it.
  Future<bool> flush() async {
    await _upload();
    return _latest == null || identical(_uploaded, _latest);
  }

  Future<void> _upload() {
    final running = _uploading;
    if (running != null) {
      if (identical(_uploadingState, _latest)) return running;
      // An older save is on its way up: send the latest once it is done.
      return running.then((_) => _upload());
    }
    final state = _latest;
    if (state == null || identical(state, _uploaded)) return Future.value();
    final generation = _generation;
    _uploadingState = state;
    final job = () async {
      try {
        if (!await cloud.signIn().timeout(timeout)) return;
        final ok = await cloud
            .save(
              encodeSave(state),
              description: 'Town Level ${state.growth.level}',
              playedMs: math.max(0, state.lastSeenMs - state.installMs),
              // Old saves were filed by their Dawns: never below those.
              progress: state.dawnCount + state.growth.level,
            )
            .timeout(timeout);
        // The old game, sent before a Delete save: the cloud is still out
        // of date on purpose, so the reset flag stays.
        if (ok && generation == _generation) {
          _lastUpload = clock.now();
          _uploaded = state;
          await resetFlag.clear();
        }
      } catch (e) {
        debugPrint('cloud upload skipped: $e');
      } finally {
        _uploading = null;
        _uploadingState = null;
      }
    }();
    return _uploading = job;
  }

  @override
  Future<void> deleteAll() async {
    // From now on the cloud copy is out of date on purpose.
    _generation++;
    _lastUpload = null;
    _latest = null;
    _uploaded = null;
    await resetFlag.set();
    await local.deleteAll();
  }
}

/// A tiny persistent flag: "the player reset their game; don't restore
/// the cloud copy until the new game has replaced it".
abstract interface class ResetFlag {
  Future<bool> isSet();
  Future<void> set();
  Future<void> clear();
}

class FileResetFlag implements ResetFlag {
  FileResetFlag(this._directory);

  final Future<Directory> Function() _directory;

  Future<File> get _file async =>
      File('${(await _directory()).path}/cloud_reset.flag');

  @override
  Future<bool> isSet() async => (await _file).exists();

  @override
  Future<void> set() async {
    final f = await _file;
    await f.parent.create(recursive: true);
    await f.writeAsString('1', flush: true);
  }

  @override
  Future<void> clear() async {
    final f = await _file;
    if (await f.exists()) await f.delete();
  }
}

class MemoryResetFlag implements ResetFlag {
  bool value = false;

  @override
  Future<bool> isSet() async => value;

  @override
  Future<void> set() async => value = true;

  @override
  Future<void> clear() async => value = false;
}
