import 'package:flutter/material.dart';

import 'hika_motion.dart';

/// Android page motion built from [HikaMotion] tokens.
///
/// A pushed page slides in a short distance from the end side (the left in
/// RTL) and fades in. A full screen dialog route (Auth, Phone) rises the same
/// short distance from the bottom and fades in. With reduced motion on it only
/// fades. The page below stays still.
class HikaPageTransitionsBuilder extends PageTransitionsBuilder {
  const HikaPageTransitionsBuilder();

  /// Share of the page size the page travels: the width for a push, the
  /// height for a full screen dialog.
  static const _slideDistance = 0.1;

  static final _curve = CurveTween(curve: Curves.easeOutCubic);

  static final _slide = Tween<Offset>(
    begin: const Offset(_slideDistance, 0),
    end: Offset.zero,
  );

  static final _rise = Tween<Offset>(
    begin: const Offset(0, _slideDistance),
    end: Offset.zero,
  );

  @override
  Duration get transitionDuration => HikaMotion.slowIn;

  @override
  Duration get reverseTransitionDuration => HikaMotion.slowOut;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final progress = animation.drive(_curve);
    final fade = FadeTransition(opacity: progress, child: child);
    if (MediaQuery.disableAnimationsOf(context)) return fade;
    if (route.fullscreenDialog) {
      return SlideTransition(position: progress.drive(_rise), child: fade);
    }

    return SlideTransition(
      position: progress.drive(_slide),
      // Flips the offset in RTL, so the page comes in from the left.
      textDirection: Directionality.of(context),
      child: fade,
    );
  }
}
