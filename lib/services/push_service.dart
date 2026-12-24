/// Notifications the server sends (1.7): the phone's address for them.
/// Nothing is asked for before the player switches them on.
abstract interface class PushService {
  bool get supported;

  /// This phone's address, or null when there is none now.
  Future<String?> address();

  /// Gives the address up; older ones stop working.
  Future<void> forget();
}

class NoPush implements PushService {
  const NoPush();

  @override
  bool get supported => false;

  @override
  Future<String?> address() async => null;

  @override
  Future<void> forget() async {}
}

class FakePush implements PushService {
  String? token = 'phone-address-for-tests';
  int forgotten = 0;

  @override
  bool get supported => true;

  @override
  Future<String?> address() async => token;

  @override
  Future<void> forget() async => forgotten++;
}
