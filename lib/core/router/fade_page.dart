import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../theme/hika_motion.dart';

final _curve = CurveTween(curve: Curves.easeOutCubic);

/// A page that only fades, on every platform.
///
/// For top-level `go` routes (splash, welcome, gates, the shell): `go`
/// replaces the stack, so a slide would read as a push with nothing to go
/// back to.
CustomTransitionPage<void> fadePage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      // Equals the package default today; kept so the token drives the timing.
      // ignore: avoid_redundant_argument_values
      transitionDuration: HikaMotion.slowIn,
      reverseTransitionDuration: HikaMotion.slowOut,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation.drive(_curve), child: child),
      child: child,
    );
