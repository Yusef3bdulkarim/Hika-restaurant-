import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/skeleton.dart';

/// The saved addresses while the first ones load (design `M7-27-Loading`):
/// three cards with the shape of `AddressCard`.
class AddressesSkeleton extends StatelessWidget {
  const AddressesSkeleton({super.key});

  static const cardCount = 3;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: AppLocalizations.of(context).addressesLoading,
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [for (var i = 0; i < cardCount; i++) const _Card()],
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card();

  static const _circle = 40.0;

  /// Width, as a part of the text column, and height of each bar.
  static const _bars = [(0.35, 16.0), (0.45, 13.0), (0.85, 13.0), (0.6, 13.0)];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      // Out of the shimmer, which gives everything inside it one color.
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(HikaSpacing.lg),
        child: HikaShimmer(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: HikaSpacing.md,
            children: [
              const SkeletonBox.circle(size: _circle),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: HikaSpacing.sm,
                  children: [
                    for (final (widthFactor, height) in _bars)
                      FractionallySizedBox(
                        widthFactor: widthFactor,
                        child: SkeletonBox(height: height),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
