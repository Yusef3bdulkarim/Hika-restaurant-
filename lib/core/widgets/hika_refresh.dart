import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// Pull to refresh (design `M1-Feedback`): a white circle with a `primary`
/// arc, the old content stays on screen. [child] must be a scroll view that
/// can always be pulled (`AlwaysScrollableScrollPhysics` when it may be short).
///
/// The circle comes down from [edgeOffset]: the height of the status bar on a
/// page that draws behind it, so the circle does not stop under the clock.
class HikaRefresh extends StatelessWidget {
  const HikaRefresh({
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
    super.key,
  });

  final RefreshCallback onRefresh;
  final double edgeOffset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return RefreshIndicator(
      onRefresh: onRefresh,
      edgeOffset: edgeOffset,
      color: c.primary,
      backgroundColor: c.surface,
      child: child,
    );
  }
}
