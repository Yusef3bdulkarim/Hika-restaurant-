import '../entities/app_user.dart';

abstract interface class AuthRepository {
  /// Emits the signed-in user, or `null` for a guest, on every session change.
  Stream<AppUser?> watchSession();
}
