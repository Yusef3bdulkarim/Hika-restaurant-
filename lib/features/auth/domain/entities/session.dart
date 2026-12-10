import 'package:equatable/equatable.dart';

import 'app_user.dart';

/// One value of the session stream: a guest or a signed-in user.
sealed class Session extends Equatable {
  const Session();
}

/// No signed-in user. [lost] is `true` when the app did not ask for the
/// sign-out (Firebase dropped the session on its own: disabled, deleted or
/// revoked account).
final class SessionGuest extends Session {
  const SessionGuest({this.lost = false});

  final bool lost;

  @override
  List<Object> get props => [lost];
}

final class SessionUser extends Session {
  const SessionUser(this.user);

  final AppUser user;

  @override
  List<Object> get props => [user];
}
