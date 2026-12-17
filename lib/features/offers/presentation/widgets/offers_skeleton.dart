import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/dashed_border_painter.dart';
import '../../../../core/widgets/skeleton.dart';

/// The Offers page while the first offers load (design `M4-14` loading): the
/// chips row, a group title and three tickets. It does not scroll; what does
/// not fit is cut off.
class OffersSkeleton extends StatelessWidget {
  const OffersSkeleton({super.key});

  static const ticketCount = 3;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).offersLoadingLabel,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            const _Chips(),
            const _Title(),
            for (var i = 0; i < ticketCount; i++) const _Ticket(),
          ],
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips();

  /// From the design.
  static const _height = 56.0;
  static const _pillHeight = 36.0;
  static const _pillWidths = [60.0, 68.0, 68.0];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height,
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: HikaShimmer(
        child: Row(
          spacing: HikaSpacing.sm,
          children: [
            for (final width in _pillWidths)
              SkeletonBox(
                width: width,
                height: _pillHeight,
                radius: HikaRadii.full,
              ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  /// Off the spacing scale, from the design.
  static const _top = 22.0;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        _top,
        HikaSpacing.screenMargin,
        HikaSpacing.md,
      ),
      child: HikaShimmer(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: 100, height: 18),
        ),
      ),
    );
  }
}

/// The shape of a ticket. Only the card shines: the shimmer gives everything
/// inside it one color, so the darker lines and stub are drawn over it.
class _Ticket extends StatelessWidget {
  const _Ticket();

  /// The size of the real ticket.
  static const _height = 124.0;
  static const _radius = 16.0;
  static const _stubWidth = 88.0;

  /// Off the spacing scale, from the design.
  static const _lineGap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.md,
      ),
      child: SizedBox(
        height: _height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HikaShimmer(
              child: SkeletonBox(height: _height, radius: _radius),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(_radius),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(HikaSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: _lineGap,
                        children: [
                          _Line(widthFactor: 0.40, height: 12),
                          _Line(widthFactor: 0.70, height: 16),
                          _Line(widthFactor: 0.55, height: 16),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: _stubWidth, child: _Stub()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The end of the ticket, with the perforation on its start edge.
class _Stub extends StatelessWidget {
  const _Stub();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.border,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: CustomPaint(
          painter: _PerforationPainter(c.background),
          size: const Size(_PerforationPainter.width, double.infinity),
        ),
      ),
    );
  }
}

class _PerforationPainter extends CustomPainter {
  const _PerforationPainter(this.color);

  final Color color;

  static const width = 2.0;
  static const _dash = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2, size.height);
    canvas.drawPath(
      dashPath(line, dash: _dash, gap: _dash),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(_PerforationPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// A line [widthFactor] of the width it gets, darker than the card.
class _Line extends StatelessWidget {
  const _Line({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  /// Off the radius scale, from the design.
  static const _radius = 6.0;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.border,
            borderRadius: BorderRadius.circular(_radius),
          ),
        ),
      ),
    );
  }
}
