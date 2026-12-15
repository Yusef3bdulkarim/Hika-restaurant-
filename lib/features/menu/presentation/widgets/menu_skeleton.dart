import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/skeleton.dart';
import 'menu_item_row.dart';

/// The Menu tab while the first menu loads (design `M4-11` loading): a tab
/// strip, a section title and list rows, shining together. It does not
/// scroll; what does not fit is cut off.
class MenuSkeleton extends StatelessWidget {
  const MenuSkeleton({super.key});

  /// The design's row count: more than one screen holds.
  static const rowCount = 6;

  @override
  Widget build(BuildContext context) {
    final border = BorderSide(color: context.colors.border);
    return HikaShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          const _TabStrip(),
          const _SectionTitle(),
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: border)),
            child: Column(
              children: [
                for (var i = 0; i < rowCount; i++) const MenuRowSkeleton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip();

  /// Off the spacing scale, from the design.
  static const _height = 48.0;
  static const _gap = 20.0;
  static const _labelHeight = 14.0;
  static const _labelWidths = [56.0, 40.0, 36.0, 60.0, 46.0, 40.0];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      // Wider than a phone: cut off at the end, like the design.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        child: Row(
          children: [
            for (final (i, width) in _labelWidths.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              SkeletonBox(width: width, height: _labelHeight),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle();

  /// Off the spacing scale, from the design.
  static const _top = 22.0;
  static const _bottom = 14.0;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        _top,
        HikaSpacing.screenMargin,
        _bottom,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SkeletonBox(width: 84, height: 20),
      ),
    );
  }
}

/// The shape of a [MenuItemRow]: thumb, name, description, price. Goes
/// inside a [HikaShimmer].
class MenuRowSkeleton extends StatelessWidget {
  const MenuRowSkeleton({super.key});

  /// Off the spacing scale, from the design.
  static const _gap = 14.0;
  static const _lineGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(HikaSpacing.lg),
        child: SizedBox(
          height: MenuItemRow.thumbSize,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SkeletonBox(
                width: MenuItemRow.thumbSize,
                height: MenuItemRow.thumbSize,
                radius: HikaRadii.md,
              ),
              SizedBox(width: _gap),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: HikaSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(widthFactor: 0.62, height: 14),
                      SizedBox(height: _lineGap),
                      _Line(widthFactor: 0.88, height: 10),
                      Spacer(),
                      _Line(widthFactor: 0.34, height: 14),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A text line [widthFactor] of the width it gets.
class _Line extends StatelessWidget {
  const _Line({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: SkeletonBox(height: height),
    );
  }
}
