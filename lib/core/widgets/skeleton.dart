import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_radii.dart';
import '../theme/theme_context.dart';

/// Makes the [SkeletonBox]es under it shine together (design `M1-Feedback`):
/// a `background` highlight sweeps over the `surfaceMuted` shapes every
/// 1.2 s, linear. With reduced motion the shapes stay still.
///
/// Screen readers hear one «جار التحميل» for the whole block; the shapes are
/// hidden from them.
class HikaShimmer extends StatefulWidget {
  const HikaShimmer({required this.child, super.key});

  final Widget child;

  @override
  State<HikaShimmer> createState() => _HikaShimmerState();
}

class _HikaShimmerState extends State<HikaShimmer>
    with SingleTickerProviderStateMixin {
  /// Off the motion scale, from the design.
  static const _period = Duration(milliseconds: 1200);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shapes = ExcludeSemantics(child: widget.child);

    return Semantics(
      container: true,
      label: AppLocalizations.of(context).loadingLabel,
      child: MediaQuery.disableAnimationsOf(context)
          ? shapes
          : AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) => _shine(
                  bounds,
                  _controller.value,
                  base: c.surfaceMuted,
                  highlight: c.background,
                ),
                child: child,
              ),
              child: shapes,
            ),
    );
  }

  /// The design's CSS: a gradient twice as wide as the block, highlight in
  /// the middle (35-50-65 %), moved so the highlight goes from the left edge
  /// (t = 0) to one block width past the right edge (t = 1).
  static Shader _shine(
    Rect bounds,
    double t, {
    required Color base,
    required Color highlight,
  }) {
    final width = bounds.width;
    final rect = Rect.fromLTWH(
      bounds.left - width + 2 * width * t,
      bounds.top,
      2 * width,
      bounds.height,
    );
    return LinearGradient(
      colors: [base, base, highlight, base, base],
      stops: const [0, 0.35, 0.5, 0.65, 1],
    ).createShader(rect);
  }
}

/// A `surfaceMuted` shape with the real size and radius of what is loading.
/// A null [width] fills the width it gets. Put it under a [HikaShimmer].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    required this.height,
    this.width,
    this.radius = HikaRadii.sm,
    super.key,
  }) : _circle = false;

  /// A [size] × [size] circle (avatars, category icons).
  const SkeletonBox.circle({required double size, super.key})
    : width = size,
      height = size,
      radius = 0,
      _circle = true;

  final double? width;
  final double height;
  final double radius;
  final bool _circle;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.surfaceMuted;
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: _circle
            ? BoxDecoration(color: color, shape: BoxShape.circle)
            : BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
      ),
    );
  }
}
