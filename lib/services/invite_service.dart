import 'dart:async';

/// Thrown when an invite request can't reach the server; the action stays
/// queued and is retried on the next sync.
class OfflineException implements Exception {
  const OfflineException();

  @override
  String toString() => 'offline';
}

/// Where an applied invite code came from.
enum InviteSource { link, typed }

enum ApplyCodeResult {
  ok,
  invalid,
  ownCode,
  alreadyApplied,
  windowClosed,

  /// No connection; the request is queued and retried later.
  queued,
}

class InviteStatus {
  const InviteStatus({
    required this.friendsQualified,
    this.myCode,
    this.claimedOnServer = 0,
  });

  final int friendsQualified;
  final String? myCode;

  /// Friends whose rewards the server already recorded as granted. A save
  /// restored from an older backup must not grant those again.
  final int claimedOnServer;
}

/// Invite-a-friend client. The server (functions/) enforces every rule;
/// this side only asks and queues while offline.
abstract interface class InviteService {
  /// Signs in anonymously and returns this player's code (creating it once).
  Future<String?> ensureCode();

  /// The code carried by the Play install link, read once on first launch.
  Future<String?> installReferrerCode();

  Future<ApplyCodeResult> applyCode(String code, InviteSource source);

  /// Tells the server this player reached their first Dawn.
  Future<void> reportFirstDawn();

  /// Friends who qualified so far; null when offline.
  Future<InviteStatus?> status();

  /// Records on the server that rewards up to [friends] were granted.
  Future<void> claimRewards(int friends);
}

/// Normalises a typed code: upper case, no spaces, "DREAM-" prefix optional.
String? normaliseInviteCode(String input) {
  var code = input.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (!code.startsWith('DREAM-')) {
    code = code.startsWith('DREAM')
        ? 'DREAM-${code.substring(5)}'
        : 'DREAM-$code';
  }
  return RegExp(r'^DREAM-[A-Z0-9]{4,8}$').hasMatch(code) ? code : null;
}

/// In-memory fake that follows the server's rules, for app tests.
class FakeInviteService implements InviteService {
  FakeInviteService({
    this.myCode = 'DREAM-ME42',
    this.referrer,
    this.validCodes = const {'DREAM-7K2Q'},
    this.online = true,
  });

  final String myCode;
  String? referrer;
  Set<String> validCodes;
  bool online;
  int friendsQualified = 0;
  String? applied;
  bool firstDawnReported = false;
  int claimedUpTo = 0;
  final queue = <String>[];

  @override
  Future<String?> ensureCode() async => online ? myCode : null;

  @override
  Future<String?> installReferrerCode() async => referrer;

  @override
  Future<ApplyCodeResult> applyCode(String code, InviteSource source) async {
    if (!online) {
      queue.add('apply:$code');
      return ApplyCodeResult.queued;
    }
    if (code == myCode) return ApplyCodeResult.ownCode;
    if (applied != null) return ApplyCodeResult.alreadyApplied;
    if (!validCodes.contains(code)) return ApplyCodeResult.invalid;
    applied = code;
    return ApplyCodeResult.ok;
  }

  @override
  Future<void> reportFirstDawn() async {
    if (!online) {
      queue.add('firstDawn');
      throw const OfflineException();
    }
    firstDawnReported = true;
  }

  @override
  Future<InviteStatus?> status() async => online
      ? InviteStatus(
          friendsQualified: friendsQualified,
          myCode: myCode,
          claimedOnServer: claimedUpTo,
        )
      : null;

  @override
  Future<void> claimRewards(int friends) async {
    if (!online) throw const OfflineException();
    if (friends > claimedUpTo) claimedUpTo = friends;
  }
}
