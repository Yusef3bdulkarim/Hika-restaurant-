import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_shadows.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/skeleton.dart';
import 'item_stage_hero.dart';

/// The item page while the first menu loads (design `M4-12` loading): the
/// stage with a photo circle, the sheet lines, three size cards and the
/// bottom bar, shining together. It does not scroll; what does not fit is
/// cut off.
class ItemDetailsSkeleton extends StatelessWidget {
  const ItemDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).itemLoadingLabel,
      child: ExcludeSemantics(
        child: HikaShimmer(
          child: Stack(
            children: [
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: const [_Stage(), _SheetLines()],
              ),
              const PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: _BottomBar(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The stage with a `border` circle where the photo goes.
class _Stage extends StatelessWidget {
  const _Stage();

  /// Off the spacing scale, from the design.
  static const _circle = 240.0;
  static const _circleTop = 72.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.surfaceMuted,
      child: SizedBox(
        height: ItemStageHero.height - ItemStageHero.sheetOverlap,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: _circleTop),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.border,
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(dimension: _circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// Name, two description lines, price, the size title and three cards.
class _SheetLines extends StatelessWidget {
  const _SheetLines();

  /// Off the spacing scale, from the design.
  static const _gap = 10.0;
  static const _cardHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(HikaRadii.lg),
        ),
      ),
      child: const Padding(
        padding: EdgeInsets.fromLTRB(
          HikaSpacing.lg,
          HikaSpacing.xl,
          HikaSpacing.lg,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Line(widthFactor: 0.62, height: 30),
            SizedBox(height: _gap),
            _Line(widthFactor: 0.92, height: 14),
            SizedBox(height: _gap),
            _Line(widthFactor: 0.70, height: 14),
            SizedBox(height: _gap + HikaSpacing.inline),
            _Line(widthFactor: 0.34, height: 20),
            SizedBox(height: _gap * 2 + 18),
            _Line(widthFactor: 0.22, height: 18),
            SizedBox(height: _gap),
            Row(
              children: [
                Expanded(
                  child: SkeletonBox(height: _cardHeight, radius: HikaRadii.lg),
                ),
                SizedBox(width: HikaSpacing.sm),
                Expanded(
                  child: SkeletonBox(height: _cardHeight, radius: HikaRadii.lg),
                ),
                SizedBox(width: HikaSpacing.sm),
                Expanded(
                  child: SkeletonBox(height: _cardHeight, radius: HikaRadii.lg),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The qty stepper and the add button as two pills.
class _BottomBar extends StatelessWidget {
  const _BottomBar();

  /// Off the spacing scale, from the design.
  static const _pillHeight = 52.0;
  static const _stepperWidth = 124.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(HikaRadii.lg),
        ),
        boxShadow: HikaShadows.elevation2,
      ),
      child: const SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: HikaSpacing.md),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            HikaSpacing.lg,
            HikaSpacing.md,
            HikaSpacing.lg,
            0,
          ),
          child: Row(
            children: [
              SkeletonBox(
                width: _stepperWidth,
                height: _pillHeight,
                radius: HikaRadii.full,
              ),
              SizedBox(width: HikaSpacing.md),
              Expanded(
                child: SkeletonBox(height: _pillHeight, radius: HikaRadii.full),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line [widthFactor] of the width it gets.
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
