import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// Pull to refresh (design `M1-Feedback`): a white circle with a `primary`
/// arc, the old content stays on screen. [child] must be a scroll view that
/// can always be pulled (`AlwaysScrollableScrollPhysics` when it may be short).
class HikaRefresh extends StatelessWidget {
  const HikaRefresh({required this.onRefresh, required this.child, super.key});

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: c.primary,
      backgroundColor: c.surface,
      child: child,
    );
  }
}
