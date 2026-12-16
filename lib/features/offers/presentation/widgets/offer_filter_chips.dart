import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/offers.dart';

/// The filter row under the Offers header (design `M4-14`): one radio group,
/// 56 high with a line under it.
class OfferFilterChips extends StatelessWidget {
  const OfferFilterChips({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final OfferFilter selected;
  final ValueChanged<OfferFilter> onSelected;

  static const _height = 56.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: l10n.offersFilterLabel,
      container: true,
      explicitChildNodes: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.border)),
        ),
        child: Row(
          spacing: HikaSpacing.sm,
          children: [
            for (final filter in OfferFilter.values)
              _FilterChip(
                label: switch (filter) {
                  OfferFilter.all => l10n.offersFilterAll,
                  OfferFilter.codes => l10n.offersFilterCodes,
                  OfferFilter.items => l10n.offersFilterItems,
                },
                selected: filter == selected,
                onTap: () => onSelected(filter),
              ),
          ],
        ),
      ),
    );
  }
}

/// A 36 pill in a 48 touch target. Selected is dark red.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _pillHeight = 36.0;

  /// Off the 4 scale on purpose (design `M4-14`).
  static const _sidePadding = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return HikaPressable(
      onTap: onTap,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: _pillHeight),
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            decoration: BoxDecoration(
              color: selected ? c.primaryDeep : c.surface,
              borderRadius: BorderRadius.circular(HikaRadii.full),
              // The same width in both states, so the row does not move.
              border: Border.all(color: selected ? c.primaryDeep : c.border),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: (selected ? t.labelStrong : t.label).copyWith(
                  color: selected ? c.onPrimary : c.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
