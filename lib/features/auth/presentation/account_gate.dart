import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../domain/entities/auth_reason.dart';
import 'bloc/auth_bloc.dart';

/// The Auth or Phone route [requireAccount] or [openPhoneStep] has open now,
/// per router.
final _open = Expando<Future<bool>>('requireAccount');

/// Asks for an account before an account action; `true` → do the action.
///
/// Reads the [AuthBloc] above [context]:
/// - signed in → `true`, nothing opens
/// - guest → pushes `/auth` ([reason] as `?reason=`, none for
///   [AuthReason.general]) → its result
/// - needs phone → pushes `/phone` → its result
/// - unknown (only before the splash is done) → `false`, nothing opens
///
/// A route closed with no value counts as `false`. A call while a route it
/// opened is still open gets that call's Future, so a double tap opens one
/// screen. The gate shows no message itself.
///
/// The guard clears only when the route pops: a `go()` that removes the open
/// Auth or Phone route without a pop leaves it set, and every later call gets
/// a Future that never completes. Nothing may `go()` over Auth or Phone.
Future<bool> requireAccount(BuildContext context, AuthReason reason) {
  final router = GoRouter.of(context);
  final open = _open[router];
  if (open != null) return open;

  final String location;
  switch (context.read<AuthBloc>().state) {
    case AuthSignedIn():
      return Future.value(true);
    case AuthUnknown():
      return Future.value(false);
    case AuthGuest():
      location = reason == AuthReason.general
          ? AppRoutes.auth
          : '${AppRoutes.auth}?reason=${reason.name}';
    case AuthNeedsPhone():
      location = AppRoutes.phone;
  }

  final result = _push(router, location);
  _open[router] = result;
  return result;
}

/// Opens the phone step for the account that is signed in: the server has no
/// profile for it (checkout 06 Q21). `true` after a save, `false` when it is
/// closed any other way. Behind the same guard as [requireAccount]: a call
/// while Auth or Phone is open gets that call's Future, so a double tap opens
/// one screen.
Future<bool> openPhoneStep(BuildContext context) {
  final router = GoRouter.of(context);
  final open = _open[router];
  if (open != null) return open;
  final result = _push(router, AppRoutes.phone);
  _open[router] = result;
  return result;
}

Future<bool> _push(GoRouter router, String location) async {
  try {
    return await router.push<bool>(location) ?? false;
  } finally {
    _open[router] = null;
  }
}
