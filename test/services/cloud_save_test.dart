import 'dart:async';

import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/cloud_save.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// A cloud whose uploads wait until the test lets them finish.
class GatedCloud extends FakeCloudSave {
  GatedCloud() : super();

  final gates = <Completer<void>>[];

  @override
  Future<bool> save(
    String data, {
    required String description,
    required int playedMs,
    required int progress,
  }) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return super.save(
      data,
      description: description,
      playedMs: playedMs,
      progress: progress,
    );
  }

  void releaseAll() {
    for (final g in gates) {
      if (!g.isCompleted) g.complete();
    }
  }
}

/// A phone save whose writes wait until the test lets them finish.
class GatedLocal extends MemorySaveService {
  Completer<void>? gate;

  @override
  Future<void> save(GameState state) async {
    final g = gate;
    if (g != null) await g.future;
    await super.save(state);
  }
}

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late MemorySaveService local;
  late FakeCloudSave cloud;
  late FakeClock clock;
  late MemoryResetFlag flag;
  late CloudBackedSaveService save;

  GameState game(double earned, {int dawns = 0, int seen = 1000}) =>
      GameState.initial(0)
          .copyWith(totalEarned: earned, dawnCount: dawns, lastSeenMs: seen);

  setUp(() {
    local = MemorySaveService();
    cloud = FakeCloudSave();
    clock = FakeClock(DateTime(2027, 1, 1));
    flag = MemoryResetFlag();
    save = CloudBackedSaveService(
      local: local,
      cloud: cloud,
      clock: clock,
      resetFlag: flag,
    );
  });

  test('a new phone picks up the cloud save, and keeps it locally', () async {
    cloud.data = encodeSave(game(5e6, dawns: 3));
    final r = await save.load();
    expect(r.source, SaveSource.cloud);
    expect(r.state!.dawnCount, 3);
    expect(save.loadedFromCloud, isTrue);
    expect((await local.load()).state!.dawnCount, 3);
  });

  test('the phone wins when it is further along', () async {
    await local.save(game(9e6, dawns: 5));
    cloud.data = encodeSave(game(5e6, dawns: 3));
    final r = await save.load();
    expect(r.state!.dawnCount, 5);
    expect(save.loadedFromCloud, isFalse);
  });

  test('the cloud wins over a phone that only just started', () async {
    await local.save(game(100));
    cloud.data = encodeSave(game(5e6, dawns: 3));
    expect((await save.load()).state!.dawnCount, 3);
  });

  test(
    'offline, signed out or a broken cloud copy: the phone save is used',
    () async {
      await local.save(game(100, dawns: 1));
      cloud
        ..data = encodeSave(game(5e6, dawns: 3))
        ..offline = true;
      expect((await save.load()).state!.dawnCount, 1);
      cloud
        ..offline = false
        ..signedIn = false;
      expect((await save.load()).state!.dawnCount, 1);
      cloud
        ..signedIn = true
        ..data = '{not json';
      expect((await save.load()).state!.dawnCount, 1);
    },
  );

  test(
    'uploads at most every two minutes, and flush sends the latest',
    () async {
      await save.save(game(1));
      await Future<void>.delayed(Duration.zero);
      expect(cloud.uploads, 1);
      await save.save(game(2));
      await Future<void>.delayed(Duration.zero);
      expect(cloud.uploads, 1, reason: 'too soon');
      expect(await save.flush(), isTrue);
      expect(cloud.uploads, 2);
      expect(decodeSave(cloud.data!).totalEarned, 2);
      clock.advance(const Duration(minutes: 3));
      await save.save(game(3));
      await Future<void>.delayed(Duration.zero);
      expect(cloud.uploads, 3);
    },
  );

  test('a deleted save never brings the old cloud town back', () async {
    cloud.data = encodeSave(game(5e6, dawns: 3));
    await save.deleteAll();
    cloud.offline = true;
    await save.save(game(0)); // fresh game, upload fails
    await Future<void>.delayed(Duration.zero);
    cloud.offline = false;
    final r = await save.load();
    expect(r.state!.dawnCount, 0, reason: 'reset flag still set');
    // Once the fresh game reaches the cloud, the flag clears.
    expect(await save.flush(), isTrue);
    expect(await flag.isSet(), isFalse);
    expect(decodeSave(cloud.data!).dawnCount, 0);
  });

  test('without Play Games nothing changes', () async {
    final plain = CloudBackedSaveService(
      local: local,
      cloud: const NoCloudSave(),
      clock: clock,
      resetFlag: flag,
    );
    await plain.save(game(7));
    expect((await plain.load()).state!.totalEarned, 7);
    expect(await plain.flush(), isFalse);
  });

  test('an upload of the old town that finishes after Delete save does not '
      'clear the reset flag', () async {
    final gated = GatedCloud();
    final svc = CloudBackedSaveService(
      local: local,
      cloud: gated,
      clock: clock,
      resetFlag: flag,
    );
    await svc.save(game(5e6, dawns: 3)); // the old town starts uploading
    await settle();
    expect(gated.gates, hasLength(1));
    await svc.deleteAll();
    await svc.save(game(0)); // the fresh game
    gated.releaseAll(); // the old upload lands after the reset
    await settle();
    gated.releaseAll();
    await settle();
    // The cloud must end up with the fresh game, or the flag must still be
    // set; never the old town with the flag cleared.
    final cloudDawns = decodeSave(gated.data!).dawnCount;
    expect(
      cloudDawns == 0 || await flag.isSet(),
      isTrue,
      reason: 'the old town would come back at the next start',
    );
    expect(await svc.flush(), isTrue);
    gated.releaseAll();
    await settle();
    expect(decodeSave(gated.data!).dawnCount, 0);
    expect(await flag.isSet(), isFalse);
    expect((await svc.load()).state!.dawnCount, 0);
  });

  test('a phone write of the old town still running during Delete save is '
      'never uploaded', () async {
    final slow = GatedLocal()..gate = Completer<void>();
    final svc = CloudBackedSaveService(
      local: slow,
      cloud: cloud,
      clock: clock,
      resetFlag: flag,
    );
    final old = svc.save(game(5e6, dawns: 3)); // autosave of the old town
    final reset = svc.deleteAll();
    slow.gate!.complete();
    await old;
    await reset;
    await settle();
    expect(
      cloud.data == null || decodeSave(cloud.data!).dawnCount == 0,
      isTrue,
      reason: 'the old town reached the cloud after the reset',
    );
    expect(await flag.isSet(), isTrue);
  });

  test('a save made while an upload runs is uploaded by flush', () async {
    final gated = GatedCloud();
    final svc = CloudBackedSaveService(
      local: local,
      cloud: gated,
      clock: clock,
      resetFlag: flag,
    );
    await svc.save(game(1));
    await settle();
    await svc.save(game(2));
    final flushed = svc.flush();
    await settle();
    gated.releaseAll();
    await settle();
    gated.releaseAll();
    expect(await flushed, isTrue);
    expect(decodeSave(gated.data!).totalEarned, 2);
  });

  test('flush reports a save made after the last upload as not sent', () async {
    await save.save(game(1));
    await settle();
    expect(cloud.uploads, 1);
    cloud.offline = true;
    await save.save(game(2));
    expect(await save.flush(), isFalse);
  });

  test('uploads keep going after the clock moves backwards', () async {
    await save.save(game(1));
    await settle();
    expect(cloud.uploads, 1);
    clock.advance(const Duration(hours: -5));
    await save.save(game(2));
    await settle();
    clock.advance(const Duration(minutes: 3));
    await save.save(game(3));
    await settle();
    expect(cloud.uploads, greaterThan(1));
  });
}
