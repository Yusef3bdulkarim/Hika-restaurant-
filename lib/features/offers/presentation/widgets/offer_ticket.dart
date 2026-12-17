import 'package:flutter/material.dart';

import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/dashed_border_painter.dart';

/// The ticket shape shared by code and item offers (design `M4-14`): the offer
/// on the start side, and a red stub with the discount on the end side.
///
/// Screen readers skip the stub, so the ticket around it must say the discount
/// itself.
class OfferTicket extends StatelessWidget {
  const OfferTicket({
    required this.value,
    required this.unit,
    required this.body,
    this.footer,
    this.highlighted = false,
    super.key,
  });

  /// The big text on the stub: «20%», «15».
  final String value;

  /// The small line under [value]: «خصم», «ج.م».
  final String unit;
  final Widget body;

  /// The action row under the [body]. It is 48 high for the touch target, and
  /// its paddings are cut so a 36 high button sits where the design has it.
  final Widget? footer;

  /// A thicker green border: the offer is in the cart.
  final bool highlighted;

  static const _minHeight = 124.0;
  static const _borderWidth = 1.0;
  static const _highlightWidth = 2.0;
  static const _bodyPadding = 14.0;
  static const _footerPadding = EdgeInsets.only(top: 2, bottom: 8);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final footer = this.footer;
    return CustomPaint(
      painter: _TicketPainter(
        surface: c.surface,
        stub: c.primary,
        perforation: c.border,
        border: highlighted ? c.positiveDeep : c.border,
        borderWidth: highlighted ? _highlightWidth : _borderWidth,
        textDirection: Directionality.of(context),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: HikaSpacing.lg,
                top: _bodyPadding,
                end: _TicketPainter.stubWidth + _bodyPadding,
                bottom: footer == null ? _bodyPadding : 0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  body,
                  if (footer != null)
                    Padding(
                      padding: _footerPadding,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: HikaSpacing.minTouchTarget,
                        ),
                        child: footer,
                      ),
                    ),
                ],
              ),
            ),
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: 0,
              width: _TicketPainter.stubWidth,
              child: ExcludeSemantics(
                child: _StubText(value: value, unit: unit),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StubText extends StatelessWidget {
  const _StubText({required this.value, required this.unit});

  final String value;
  final String unit;

  static const _valueSize = 30.0;
  static const _valueLineHeight = 33.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.sm),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // A long value or a large font shrinks to the stub, never wraps.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: t.display.copyWith(
                color: c.onPrimary,
                fontSize: _valueSize,
                height: _valueLineHeight / _valueSize,
              ),
            ),
          ),
          Text(
            unit,
            maxLines: 1,
            style: t.captionSemibold.copyWith(color: c.onPrimary),
          ),
        ],
      ),
    );
  }
}

/// Draws the card with its two notches cut out, so the page shows through them.
class _TicketPainter extends CustomPainter {
  const _TicketPainter({
    required this.surface,
    required this.stub,
    required this.perforation,
    required this.border,
    required this.borderWidth,
    required this.textDirection,
  });

  final Color surface;
  final Color stub;
  final Color perforation;
  final Color border;
  final double borderWidth;
  final TextDirection textDirection;

  static const stubWidth = 88.0;
  static const _radius = 16.0;
  static const _notchRadius = 9.0;
  static const _perforationWidth = 2.0;
  static const _perforationDash = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rtl = textDirection == TextDirection.rtl;
    final stubEdge = rtl ? stubWidth : size.width - stubWidth;
    // The perforation is on the stub side of the edge.
    final perforationX = stubEdge + (rtl ? -1 : 1) * _perforationWidth / 2;
    final outline = _outline(size, perforationX);
    final stubRect = rtl
        ? Rect.fromLTRB(0, 0, stubEdge, size.height)
        : Rect.fromLTRB(stubEdge, 0, size.width, size.height);
    final perforationLine = Path()
      ..moveTo(perforationX, _notchRadius)
      ..lineTo(perforationX, size.height - _notchRadius);

    canvas
      ..drawPath(outline, Paint()..color = surface)
      ..drawPath(
        Path.combine(
          PathOperation.intersect,
          outline,
          Path()..addRect(stubRect),
        ),
        Paint()..color = stub,
      )
      ..drawPath(
        dashPath(
          perforationLine,
          dash: _perforationDash,
          gap: _perforationDash,
        ),
        _stroke(perforation, _perforationWidth),
      )
      ..drawPath(outline, _stroke(border, borderWidth));
  }

  /// The rounded card without a half circle at each end of the perforation.
  Path _outline(Size size, double perforationX) {
    // Inset by half the border so the line sits inside the box, like a CSS border.
    final rect = (Offset.zero & size).deflate(borderWidth / 2);
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(_radius)));
    final notches = Path();
    for (final y in [0.0, size.height]) {
      notches.addOval(
        Rect.fromCircle(center: Offset(perforationX, y), radius: _notchRadius),
      );
    }
    return Path.combine(PathOperation.difference, card, notches);
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_TicketPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.stub != stub ||
      oldDelegate.perforation != perforation ||
      oldDelegate.border != border ||
      oldDelegate.borderWidth != borderWidth ||
      oldDelegate.textDirection != textDirection;
}
