import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../error/failure.dart';

/// Maps any Firebase SDK error (Firestore, Auth, Functions, Storage — all
/// extend [FirebaseException]) to a typed [Failure]. Unknown codes →
/// [ServerFailure].
Failure mapFirebaseException(FirebaseException e) => switch (e.code) {
  'unavailable' ||
  'network-request-failed' ||
  'deadline-exceeded' => const NetworkFailure(),
  'permission-denied' => const PermissionFailure(),
  'not-found' => const NotFoundFailure(),
  'resource-exhausted' || 'too-many-requests' => const RateLimitFailure(),
  _ => const ServerFailure(),
};

/// Maps an error of a callable. On iOS a call with no network ends with
/// `unknown`, where Android gives `unavailable`: there every `unknown` counts
/// as offline.
Failure mapCallableException(FirebaseException e) =>
    e.code == 'unknown' && defaultTargetPlatform == TargetPlatform.iOS
    ? const NetworkFailure()
    : mapFirebaseException(e);
