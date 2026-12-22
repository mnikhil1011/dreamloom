import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../invite_service.dart';

/// Invite-a-friend client over Firebase: anonymous sign-in, five callable
/// Cloud Functions (functions/src/index.ts) and the Play Install Referrer
/// read through a small Kotlin bridge (MainActivity.kt).
class FirebaseInvites implements InviteService {
  FirebaseInvites({FirebaseFunctions? functions, InviteCall? call})
    : _fn = functions,
      _callOverride = call;

  FirebaseFunctions? _fn;
  FirebaseFunctions get _functions => _fn ??= FirebaseFunctions.instance;

  /// Replaces the network call in tests.
  final InviteCall? _callOverride;
  static const _referrer = MethodChannel('com.dreamloom.idle/referrer');

  Future<bool> _signIn() async {
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, Object?>?> _call(
    String name, [
    Map<String, Object?> data = const {},
  ]) async {
    final override = _callOverride;
    if (override != null) return override(name, data);
    if (!await _signIn()) return null;
    try {
      final r = await _functions.httpsCallable(name).call<Object?>(data);
      final v = r.data;
      return v is Map ? v.cast<String, Object?>() : const {};
    } on FirebaseFunctionsException catch (e) {
      return {'error': e.code, 'reason': e.details};
    } catch (_) {
      return null; // offline: callers retry later
    }
  }

  @override
  Future<String?> ensureCode() async {
    final r = await _call('createCode');
    return r?['code'] as String?;
  }

  @override
  Future<String?> installReferrerCode() async {
    try {
      final raw = await _referrer.invokeMethod<String>('getReferrer');
      return parseReferrer(raw);
    } catch (_) {
      return null;
    }
  }

  /// The Play referrer is a query string, e.g. "referrer=DREAM-7K2Q" or
  /// "utm_source=...&referrer=DREAM-7K2Q"; a bare code also works.
  static String? parseReferrer(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final decoded = Uri.decodeComponent(raw);
    for (final part in decoded.split('&')) {
      final kv = part.split('=');
      if (kv.length == 2 && (kv[0] == 'referrer' || kv[0] == 'code')) {
        return normaliseInviteCode(kv[1]);
      }
    }
    return normaliseInviteCode(decoded);
  }

  @override
  Future<ApplyCodeResult> applyCode(String code, InviteSource source) async {
    final r = await _call('applyCode', {'code': code, 'source': source.name});
    // The server answers every verdict on a code as data ({ok, reason}).
    // A call error (offline, App Check not ready, a busy transaction,
    // quota) says nothing about the code: keep it and try again later.
    // Read as "invalid", it would be dropped for good, gift and all.
    if (r == null || r.containsKey('error')) return ApplyCodeResult.queued;
    if (r['ok'] == true) return ApplyCodeResult.ok;
    return switch (r['reason']) {
      'own-code' => ApplyCodeResult.ownCode,
      'already-applied' => ApplyCodeResult.alreadyApplied,
      'window-closed' => ApplyCodeResult.windowClosed,
      _ => ApplyCodeResult.invalid,
    };
  }

  /// Without a connection the plugin throws a FirebaseFunctionsException
  /// (usually "internal" or "unavailable"), which [_call] turns into an
  /// error map, not null. The server's reportFirstDawn and claimReward
  /// never answer with an error on success, so any error means "not
  /// recorded": throw, and the caller retries on the next sync.
  static void _requireOk(Map<String, Object?>? r) {
    if (r == null || r.containsKey('error')) throw const OfflineException();
  }

  @override
  Future<void> reportFirstDawn() async {
    _requireOk(await _call('reportFirstDawn'));
  }

  @override
  Future<InviteStatus?> status() async {
    final r = await _call('listRewards');
    if (r == null || r.containsKey('error')) return null;
    return InviteStatus(
      friendsQualified: (r['qualified'] as num?)?.toInt() ?? 0,
      myCode: r['code'] as String?,
      claimedOnServer: (r['claimed'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> claimRewards(int friends) async {
    _requireOk(await _call('claimReward', {'upTo': friends}));
  }
}

/// A callable Cloud Function: the result map, an `error` map for a
/// FirebaseFunctionsException, or null when it couldn't be reached.
typedef InviteCall = Future<Map<String, Object?>?> Function(
  String name,
  Map<String, Object?> data,
);
