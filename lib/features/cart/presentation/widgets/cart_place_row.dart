import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../address/domain/entities/address.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../address/presentation/bloc/delivery_place_bloc.dart';

/// Where the order goes (design `M5-15-Cart`: noarea, location, areaclosed),
/// with the live fee of the area. A tap anywhere is a tap on its button.
///
/// Gray bars until the area is known. A closed area, or one that is gone, looks
/// like no choice.
class CartPlaceRow extends StatelessWidget {
  const CartPlaceRow({required this.state, required this.onTap, super.key});

  final DeliveryPlaceState state;
  final VoidCallback onTap;

  // Design values. The button keeps its own space at the end.
  static const _padding = EdgeInsetsDirectional.fromSTEB(
    HikaSpacing.md,
    HikaSpacing.sm,
    HikaSpacing.xs,
    HikaSpacing.sm,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final (place, action) = switch (state) {
      DeliveryPlaceState(isReady: false) ||
      DeliveryPlaceState(
        area: AreaPending(),
      ) => (const _PlaceSkeleton(), l10n.cartPlaceChange),
      DeliveryPlaceState(area: AreaFound(:final area), :final address)
          when area.isOpen =>
        (
          _PlaceText(
            title: l10n.cartPlaceTo(
              address == null ? area.name : _addressName(l10n, address.label),
            ),
            details: [if (address != null) area.name, _fee(l10n, area.fee)],
          ),
          l10n.cartPlaceChange,
        ),
      DeliveryPlaceState(area: NoArea() || AreaMissing() || AreaFound()) => (
        _PlaceText(title: l10n.cartPlaceChoose, details: [l10n.areasSubtitle]),
        l10n.cartPlacePick,
      ),
    };

    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          children: [
            const _Pin(),
            const SizedBox(width: HikaSpacing.md),
            Expanded(child: place),
            const SizedBox(width: HikaSpacing.md),
            _Action(action),
          ],
        ),
      ),
    );
  }

  String _addressName(AppLocalizations l10n, AddressLabel label) =>
      switch (label) {
        HomeLabel() => l10n.addressHome,
        WorkLabel() => l10n.addressWork,
        OtherLabel(:final name) => name,
      };

  String _fee(AppLocalizations l10n, AreaFee fee) => switch (fee) {
    FixedFee(:final amount) => l10n.cartPlaceFee(l10n.money(amount)),
    FeeByPhone() => l10n.cartPlaceFeeByPhone,
  };
}

class _Pin extends StatelessWidget {
  const _Pin();

  // Design values.
  static const _size = 40.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primaryTint, shape: BoxShape.circle),
      child: HikaIcon(HikaIcons.pin, size: _iconSize, color: c.primary),
    );
  }
}

/// [details] share a line while they fit.
class _PlaceText extends StatelessWidget {
  const _PlaceText({required this.title, required this.details});

  final String title;
  final List<String> details;

  /// Design value, off the 4 scale.
  static const _detailsGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.bodyStrong.copyWith(color: c.textPrimary)),
        Wrap(
          spacing: _detailsGap,
          children: [
            for (final detail in details)
              Text(detail, style: t.caption.copyWith(color: c.textSecondary)),
          ],
        ),
      ],
    );
  }
}

/// The title and the fee while the area is not known.
class _PlaceSkeleton extends StatelessWidget {
  const _PlaceSkeleton();

  @override
  Widget build(BuildContext context) => const HikaShimmer(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.inline,
      children: [
        FractionallySizedBox(widthFactor: 0.7, child: SkeletonBox(height: 14)),
        FractionallySizedBox(widthFactor: 0.5, child: SkeletonBox(height: 12)),
      ],
    ),
  );
}

/// Only the look of a button: the whole row is the one that taps.
class _Action extends StatelessWidget {
  const _Action(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: HikaSpacing.minTouchTarget),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: context.textStyles.labelStrong.copyWith(
            color: context.colors.primaryDeep,
          ),
        ),
      ),
    ),
  );
}
