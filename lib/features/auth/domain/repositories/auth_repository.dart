abstract interface class AuthRepository {
  /// Emits the signed-in user's uid, or `null` for a guest, on every session
  /// change.
  Stream<String?> watchUid();
}
