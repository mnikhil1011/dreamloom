import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/cloud_save.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
