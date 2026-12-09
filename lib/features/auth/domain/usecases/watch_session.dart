import '../../../../core/result/api_result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Emits the signed-in user with whether they have a profile, or `null` for a
/// guest, on every session change. Values keep the session order.
class WatchSession {
  WatchSession(this._authRepository, this._profileRepository);

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  Stream<AppUser?> call() => _authRepository.watchUid().asyncMap(_toUser);

  /// A failed profile read counts as "has a profile": the user is never sent
  /// to the phone screen because of a network error (D3).
  Future<AppUser?> _toUser(String? uid) async {
    if (uid == null) return null;
    final hasProfile = switch (await _profileRepository.hasProfile(uid)) {
      ApiSuccess(:final data) => data,
      ApiFailure() => true,
    };
    return AppUser(uid: uid, hasProfile: hasProfile);
  }
}
