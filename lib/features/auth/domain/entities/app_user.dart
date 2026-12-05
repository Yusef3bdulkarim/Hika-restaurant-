import 'package:equatable/equatable.dart';

/// The signed-in user. Holds only the Firebase `uid` for now; profile fields
/// are added when a screen needs them.
final class AppUser extends Equatable {
  const AppUser({required this.uid});

  final String uid;

  @override
  List<Object> get props => [uid];
}
