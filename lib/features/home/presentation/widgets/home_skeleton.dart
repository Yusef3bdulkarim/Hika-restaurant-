import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/skeleton.dart';
import 'home_item_card.dart';

/// Home under its red header while the first data loads (design `M3-08`
/// loading): the banners, the category grid and the best sellers, shining
/// together.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  // Off the spacing and radii scales, from the design.
  static const _photoRadius = 16.0;
  static const _banner = SkeletonBox(
    width: 320,
    height: 200,
    radius: HikaRadii.lg,
  );
  static const _card = SkeletonBox(
    width: HomeItemCard.size,
    height: HomeItemCard.size,
    radius: _photoRadius,
  );

  @override
  Widget build(BuildContext context) {
    return const HikaShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: HikaSpacing.lg),
          _CutRow(children: [_banner, _banner]),
          _Title(width: 92),
          _TileGrid(photoRadius: _photoRadius),
          _Title(width: 110),
          _CutRow(children: [_card, _card, _card]),
        ],
      ),
    );
  }
}

/// A row wider than a phone, cut off at the end.
class _CutRow extends StatelessWidget {
  const _CutRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      child: Row(spacing: HikaSpacing.md, children: children),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.width});

  final double width;

  // Off the spacing scale, from the design.
  static const _padding = EdgeInsets.fromLTRB(
    HikaSpacing.screenMargin,
    34,
    HikaSpacing.screenMargin,
    14,
  );
  static const _height = 22.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _padding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SkeletonBox(width: width, height: _height),
      ),
    );
  }
}

/// 4 × 2 tiles, each with the line of its name.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.photoRadius});

  final double photoRadius;

  static const _columns = 4;
  static const _rows = 2;

  // Off the spacing and radii scales, from the design.
  static const _rowGap = 14.0;
  static const _columnGap = 10.0;
  static const _nameHeight = 12.0;
  static const _nameRadius = 6.0;
  static const _nameWidthFactor = 0.6;

  @override
  Widget build(BuildContext context) {
    final tile = Expanded(
      child: Column(
        spacing: HikaSpacing.sm,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: SkeletonBox(height: double.infinity, radius: photoRadius),
          ),
          const FractionallySizedBox(
            widthFactor: _nameWidthFactor,
            child: SkeletonBox(height: _nameHeight, radius: _nameRadius),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      child: Column(
        spacing: _rowGap,
        children: [
          for (var row = 0; row < _rows; row++)
            Row(
              spacing: _columnGap,
              children: [for (var i = 0; i < _columns; i++) tile],
            ),
        ],
      ),
    );
  }
}
