import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_pressable.dart';

/// A pick-one tile (design `M1-Selections`): pizza size, time slot.
///
/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
/// A null [onTap] means unavailable: dashed border, disabled label, and the
/// [caption] says why («غير متاح», «مكتمل»).
/// Label and caption are read as one radio node.
class HikaChoiceChip extends StatelessWidget {
  const HikaChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
    super.key,
  });

  final String label;

  /// Second line: price, or the reason when unavailable.
  final String? caption;
  final bool selected;
  final VoidCallback? onTap;

  static const _heightWithCaption = 64.0;

  @override
  Widget build(BuildContext context) {
    final available = onTap != null;
    final style = _ChoiceChipStyle.of(
      context,
      available: available,
      selected: selected,
    );
    final caption = this.caption;

    final content = Container(
      constraints: BoxConstraints(
        minHeight: caption == null
            ? HikaSpacing.minTouchTarget
            : _heightWithCaption,
      ),
      padding: const EdgeInsets.all(HikaSpacing.xs),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(HikaRadii.md),
        border: style.border,
      ),
      // No Container alignment: it would stretch the chip to the parent's max height.
      // The min-size Column is pushed to the min height and centers the text itself.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, textAlign: TextAlign.center, style: style.label),
          if (caption != null)
            Text(caption, textAlign: TextAlign.center, style: style.caption),
        ],
      ),
    );

    return HikaPressable(
      onTap: onTap,
      // Unavailable draws as not selected, so screen readers hear the same.
      checked: selected && available,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => available
          ? content
          : CustomPaint(
              foregroundPainter: _DashedBorderPainter(
                color: context.colors.border,
              ),
              child: content,
            ),
    );
  }
}

/// Colors and text for one state (rules table in `05-selections.md`).
class _ChoiceChipStyle {
  const _ChoiceChipStyle({
    required this.background,
    required this.label,
    required this.caption,
    this.border,
  });

  factory _ChoiceChipStyle.of(
    BuildContext context, {
    required bool available,
    required bool selected,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    return switch ((available: available, selected: selected)) {
      // Unavailable wins over selected: the border is painted dashed instead.
      (available: false, selected: _) => _ChoiceChipStyle(
        background: c.background,
        label: t.bodyStrong.copyWith(color: c.textDisabled),
        caption: t.caption.copyWith(color: c.textSecondary),
      ),
      (available: true, selected: true) => _ChoiceChipStyle(
        background: c.primaryTint,
        border: Border.all(color: c.primary, width: 1.5),
        label: t.bodySemibold.copyWith(color: c.primaryDeep),
        caption: t.caption.copyWith(
          color: c.primaryDeep,
          fontWeight: FontWeight.w500,
        ),
      ),
      (available: true, selected: false) => _ChoiceChipStyle(
        background: c.surface,
        border: Border.all(color: c.borderStrong),
        label: t.bodyStrong.copyWith(color: c.textPrimary),
        caption: t.caption.copyWith(color: c.textSecondary),
      ),
    };
  }

  final Color background;
  final Border? border;
  final TextStyle label;
  final TextStyle caption;
}

/// 1 px dashed rounded border (the unavailable chip). Moves to `core/` on a 2nd use.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  static const _width = 1.0;
  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Inset by half the stroke so the line sits inside the box, like a CSS border.
    final rect = (Offset.zero & size).deflate(_width / 2);
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(HikaRadii.md)),
      );
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        dashes.addPath(metric.extractPath(d, d + _dash), Offset.zero);
      }
    }
    canvas.drawPath(
      dashes,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width,
    );
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
