import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_spinner.dart';

/// The deep red page shared by the auth screens (`M2-07`, `M2-08`): two
/// circle groups behind a [card] centered in a scroll view, and a
/// [topButton] at the top start.
class AuthDarkFrame extends StatelessWidget {
  const AuthDarkFrame({super.key, required this.topButton, required this.card});

  final Widget topButton;
  final Widget card;

  /// Design values (360 × 800), measured from the safe area top.
  static const _sideMargin = 20.0;
  static const _contentTop = 64.0;
  static const _buttonTop = 4.0;
  static const _buttonStart = 8.0;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: HikaSystemBars.onPrimary,
      child: Scaffold(
        backgroundColor: context.colors.primaryDeep,
        body: Stack(
          children: [
            const Positioned.fill(child: _Backdrop()),
            SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          _sideMargin,
                          _contentTop,
                          _sideMargin,
                          HikaSpacing.xxl,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight:
                                constraints.maxHeight -
                                _contentTop -
                                HikaSpacing.xxl,
                          ),
                          child: Center(child: card),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: _buttonTop,
                    start: _buttonStart,
                    child: topButton,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White [icon], 48 × 48, for [AuthDarkFrame.topButton]. Off when [onTap]
/// is null. [busy] shows a spinner in place of the icon and ignores taps.
class AuthDarkIconButton extends StatelessWidget {
  const AuthDarkIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.busy = false,
  });

  final HikaIcons icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool busy;

  static const _iconSize = 24.0;
  static const _spinnerTrackOpacity = 0.3;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onPrimary;
    return HikaPressable(
      semanticLabel: semanticLabel,
      onTap: busy ? null : onTap,
      builder: (context, _) => SizedBox.square(
        dimension: HikaSpacing.minTouchTarget,
        child: Center(
          child: busy
              ? HikaSpinner(
                  size: _iconSize,
                  color: color,
                  trackOpacity: _spinnerTrackOpacity,
                )
              : HikaIcon(icon, color: color),
        ),
      ),
    );
  }
}

/// The card shell on [AuthDarkFrame]: a darker red box with a faint border.
class AuthDarkCard extends StatelessWidget {
  const AuthDarkCard({super.key, required this.child});

  final Widget child;

  /// Design values, kept local (no matching tokens).
  static const _padding = EdgeInsets.fromLTRB(24, 28, 24, 24);
  static const _borderAlpha = 0.18;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryPressed,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(
          color: colors.background.withValues(alpha: _borderAlpha),
        ),
      ),
      child: Padding(padding: _padding, child: child),
    );
  }
}

/// The logo badge at the top of [AuthDarkCard], ringed in the page color.
class AuthDarkLogo extends StatelessWidget {
  const AuthDarkLogo({super.key});

  /// Design values, kept local (no matching tokens).
  static const _size = 72.0;
  static const _ringWidth = 6.0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: HikaLogoBadge(
        size: _size,
        ring: (width: _ringWidth, color: context.colors.primaryDeep),
      ),
    );
  }
}

/// The card title: `h1` font at the design's 28 / 38. Names the route for
/// screen readers.
class AuthDarkTitle extends StatelessWidget {
  const AuthDarkTitle(this.text, {super.key});

  final String text;

  static const _fontSize = 28.0;
  static const _lineHeight = 38.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      namesRoute: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: context.textStyles.h1.copyWith(
          fontSize: _fontSize,
          height: _lineHeight / _fontSize,
          color: context.colors.onPrimary,
        ),
      ),
    );
  }
}

/// Two circle groups from the design: top start and bottom end.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _CirclesPainter(
          outer: colors.primaryPressed,
          inner: colors.primary,
        ),
      ),
    );
  }
}

class _CirclesPainter extends CustomPainter {
  const _CirclesPainter({required this.outer, required this.inner});

  final Color outer;
  final Color inner;

  /// Design values (360 × 800). Radii stay fixed; each group keeps its
  /// distance from its own corner (top right, bottom left).
  static const _topFromRight = 30.0;
  static const _topY = 96.0;
  static const _topOuterRadius = 190.0;
  static const _topInnerRadius = 118.0;
  static const _bottomX = 20.0;
  static const _bottomFromBottom = 80.0;
  static const _bottomRadius = 210.0;
  static const _bottomRingRadius = 290.0;
  static const _ringWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final top = Offset(size.width - _topFromRight, _topY);
    final bottom = Offset(_bottomX, size.height - _bottomFromBottom);
    final fill = Paint()..color = outer;
    canvas
      ..drawCircle(top, _topOuterRadius, fill)
      ..drawCircle(top, _topInnerRadius, Paint()..color = inner)
      ..drawCircle(bottom, _bottomRadius, fill)
      ..drawCircle(
        bottom,
        _bottomRingRadius,
        Paint()
          ..color = outer
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringWidth,
      );
  }

  @override
  bool shouldRepaint(_CirclesPainter oldDelegate) =>
      oldDelegate.outer != outer || oldDelegate.inner != inner;
}
