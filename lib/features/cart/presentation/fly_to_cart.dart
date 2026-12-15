import 'package:flutter/material.dart';

import '../../../core/theme/hika_motion.dart';
import '../../../core/theme/hika_shadows.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/hika_icon.dart';
import '../../../core/widgets/hika_network_image.dart';

/// On the cart tab of the bottom nav (set by the shell): where an item
/// added from a list flies to.
final cartTabKey = GlobalKey(debugLabel: 'cartTab');

/// Flies a 48 circle of the item from [from] to the cart tab (design `M4-11`
/// fly): the photo ([imageUrl]) or, with no photo, the muted circle with the
/// oven icon. It takes [HikaMotion.moment] on a curve and shrinks and fades
/// as it lands.
///
/// Nothing flies with reduced motion, or when [from] or the cart tab is not
/// on screen (the shell stays mounted under a pushed page, like Search). The
/// flier is not touchable and screen readers skip it.
void flyToCart(
  BuildContext from, {
  required String? imageUrl,
  required String name,
}) {
  if (MediaQuery.disableAnimationsOf(from)) return;
  final cartTab = cartTabKey.currentContext;
  if (cartTab == null || ModalRoute.isCurrentOf(cartTab) != true) return;
  final overlay = Overlay.maybeOf(from, rootOverlay: true);
  final overlayBox = overlay?.context.findRenderObject();
  final start = _centerOf(from.findRenderObject());
  final end = _centerOf(cartTab.findRenderObject());
  if (overlay == null ||
      overlayBox is! RenderBox ||
      start == null ||
      end == null) {
    return;
  }

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Flight(
      start: overlayBox.globalToLocal(start),
      end: overlayBox.globalToLocal(end),
      imageUrl: imageUrl,
      name: name,
      onDone: () => entry
        ..remove()
        ..dispose(),
    ),
  );
  overlay.insert(entry);
}

/// The global center of [box], or null when it is not laid out on screen.
Offset? _centerOf(RenderObject? box) {
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(box.size.center(Offset.zero));
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.start,
    required this.end,
    required this.imageUrl,
    required this.name,
    required this.onDone,
  });

  /// Centers in the overlay.
  final Offset start;
  final Offset end;
  final String? imageUrl;
  final String name;

  /// Called once, when the flier has landed.
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  static const _size = 48.0;

  /// Scale when it lands.
  static const _endScale = 0.5;
  static const _path = Curves.easeInOutCubic;
  static const _shrink = Interval(0.6, 1, curve: Curves.easeIn);
  static const _fade = Interval(0.75, 1);

  late final AnimationController _controller;

  /// The curve bows out past the end, away from the start, as in the
  /// design (start 318,392 · bend 70,520 · end 187,722).
  late final Offset _bend = Offset(
    widget.end.dx + (widget.end.dx - widget.start.dx) * 0.9,
    widget.start.dy + (widget.end.dy - widget.start.dy) * 0.4,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: HikaMotion.moment)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The point at [p] (0 → 1) on the quadratic curve.
  Offset _at(double p) {
    final q = 1 - p;
    return widget.start * (q * q) + _bend * (2 * q * p) + widget.end * (p * p);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final center = _at(_path.transform(t));
        return Positioned(
          left: center.dx - _size / 2,
          top: center.dy - _size / 2,
          width: _size,
          height: _size,
          child: Opacity(
            opacity: 1 - _fade.transform(t),
            child: Transform.scale(
              scale: 1 - (1 - _endScale) * _shrink.transform(t),
              child: child,
            ),
          ),
        );
      },
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: _Flier(imageUrl: widget.imageUrl, name: widget.name),
        ),
      ),
    );
  }
}

/// The 48 circle with the `elevation1` shadow.
class _Flier extends StatelessWidget {
  const _Flier({required this.imageUrl, required this.name});

  final String? imageUrl;
  final String name;

  /// Photo inset, as the category circle.
  static const _inset = 3.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final url = imageUrl;
    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: CircleBorder(),
        shadows: HikaShadows.elevation1,
      ),
      child: url == null
          ? DecoratedBox(
              decoration: ShapeDecoration(
                color: c.surfaceMuted,
                shape: CircleBorder(side: BorderSide(color: c.border)),
              ),
              child: Center(
                child: HikaIcon(HikaIcons.oven, color: c.textSecondary),
              ),
            )
          : HikaNetworkImage(
              url: url,
              name: name,
              shape: const HikaImageCircle(),
              inset: _inset,
            ),
    );
  }
}
