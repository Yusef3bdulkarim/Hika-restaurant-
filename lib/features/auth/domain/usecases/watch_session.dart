import 'package:stream_transform/stream_transform.dart';

import '../../../../core/result/api_result.dart';
import '../entities/app_user.dart';
import '../entities/session.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Emits the signed-in user with whether they have a profile, or a guest (lost
/// when the app did not ask for the sign-out), on every session change. A
/// newer session value drops the profile read of an older one, so a slow read
/// never lands after a sign-out.
class WatchSession {
  WatchSession(this._authRepository, this._profileRepository);

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  Stream<Session> call() => _authRepository.watchUser().switchMap(
    (change) => Stream.fromFuture(_toSession(change)),
  );

  /// A failed profile read counts as "has a profile": the user is never sent
  /// to the phone screen because of a network error (D3).
  Future<Session> _toSession(
    ({String? uid, String? name, bool lost}) change,
  ) async {
    final uid = change.uid;
    if (uid == null) return SessionGuest(lost: change.lost);
    final hasProfile = switch (await _profileRepository.hasProfile(uid)) {
      ApiSuccess(:final data) => data,
      ApiFailure() => true,
    };
    return SessionUser(
      AppUser(uid: uid, hasProfile: hasProfile, name: change.name),
    );
  }
}
