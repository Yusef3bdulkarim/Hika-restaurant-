import 'package:equatable/equatable.dart';

/// The signed-in user.
///
/// [hasProfile] is `true` once the user saved a profile (`users/{uid}`
/// exists). Profile fields are added when a screen needs them.
///
/// [name] is the Google account name kept on the device, never blank; `null`
/// when the account has none.
final class AppUser extends Equatable {
  const AppUser({required this.uid, required this.hasProfile, this.name});

  final String uid;
  final bool hasProfile;
  final String? name;

  @override
  List<Object?> get props => [uid, hasProfile, name];

  /// Leaves [name] out: it is personal data and must not reach a log through
  /// a printed state.
  @override
  String toString() => 'AppUser($uid, hasProfile: $hasProfile)';
}
