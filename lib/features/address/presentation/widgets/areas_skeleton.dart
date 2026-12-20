import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/skeleton.dart';

/// The areas sheet while the first areas load (design `M2-07A-Area` loading):
/// a section title and six rows.
class AreasSkeleton extends StatelessWidget {
  const AreasSkeleton({super.key});

  static const rowCount = 6;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: AppLocalizations.of(context).areasLoading,
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Title(),
          for (var i = 0; i < rowCount; i++) const _Row(),
        ],
      ),
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title();

  /// Off the radius scale, from the design.
  static const _radius = 6.0;

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: HikaSpacing.lg, bottom: HikaSpacing.sm),
    child: HikaShimmer(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SkeletonBox(width: 80, height: 14, radius: _radius),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row();

  /// From the design.
  static const _height = 60.0;

  @override
  Widget build(BuildContext context) => Container(
    height: _height,
    // Out of the shimmer, which gives everything inside it one color.
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.colors.border)),
    ),
    child: const HikaShimmer(
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: _Bars(alignment: AlignmentDirectional.centerStart),
          ),
          Spacer(),
          Expanded(child: _Bars(alignment: AlignmentDirectional.centerEnd)),
        ],
      ),
    ),
  );
}

/// Two bars, 70 % and 50 % of the width, on the [alignment] side.
class _Bars extends StatelessWidget {
  const _Bars({required this.alignment});

  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: HikaSpacing.inline,
    children: [
      FractionallySizedBox(
        alignment: alignment,
        widthFactor: 0.7,
        child: const SkeletonBox(height: 14),
      ),
      FractionallySizedBox(
        alignment: alignment,
        widthFactor: 0.5,
        child: const SkeletonBox(height: 12),
      ),
    ],
  );
}
