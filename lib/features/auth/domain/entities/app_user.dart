import 'package:equatable/equatable.dart';

/// The signed-in user.
///
/// [hasProfile] is `true` once the user saved a profile (`users/{uid}`
/// exists). Profile fields are added when a screen needs them.
final class AppUser extends Equatable {
  const AppUser({required this.uid, required this.hasProfile});

  final String uid;
  final bool hasProfile;

  @override
  List<Object> get props => [uid, hasProfile];
}
