import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_area.dart';
import '../bloc/addresses_bloc.dart';
import '../bloc/delivery_place_bloc.dart';

/// The name of an address as the customer sees it, e.g.
/// `l10n.addressLabelText(address.label)`.
extension AddressLabelText on AppLocalizations {
  String addressLabelText(AddressLabel label) => switch (label) {
    HomeLabel() => addressHome,
    WorkLabel() => addressWork,
    OtherLabel(:final name) => name,
  };
}

/// One saved address, in «عناويني» (design `M7-27-Addresses`) and in
/// «التوصيل إلى» (`M5-15-Place`): its name, area, description, and the live fee
/// and time of the area.
///
/// Read as one radio node. [trailing] and the location button are beside it,
/// as nodes of their own, and never tap the card.
///
/// Gray bars until the area is known. A closed area, or one that is gone, fades
/// the card, says so in place of the fee, and does not tap.
class AddressCard extends StatelessWidget {
  const AddressCard({
    required this.saved,
    required this.isCurrent,
    required this.onTap,
    this.onAddLocation,
    this.trailing,
    super.key,
  });

  final SavedAddress saved;

  /// Whether the order goes to this address.
  final bool isCurrent;
  final VoidCallback onTap;

  /// Shows «إضافة الموقع» when the address has no location. Null: no button.
  final VoidCallback? onAddLocation;

  /// A 48 button at the top end corner.
  final Widget? trailing;

  // Design values. The border is painted over the padding, so the content
  // stays in place when the card becomes the current one.
  static const _verticalPadding = 14.0;
  static const _currentBorder = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final trailing = this.trailing;
    final onAddLocation = saved.address.location == null
        ? this.onAddLocation
        : null;

    return Stack(
      children: [
        HikaPressable(
          onTap: saved.area._canDeliver ? onTap : null,
          checked: isCurrent,
          inMutuallyExclusiveGroup: true,
          builder: (context, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(HikaRadii.lg),
              border: isCurrent
                  ? Border.all(color: c.primary, width: _currentBorder)
                  : Border.all(color: c.border),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                HikaSpacing.lg,
                _verticalPadding,
                HikaSpacing.lg,
                // The location button fills the bottom of the card.
                onAddLocation == null
                    ? _verticalPadding
                    : HikaSpacing.minTouchTarget,
              ),
              child: _Content(
                saved: saved,
                isCurrent: isCurrent,
                hasTrailing: trailing != null,
              ),
            ),
          ),
        ),
        if (trailing != null)
          PositionedDirectional(
            top: HikaSpacing.xs,
            end: HikaSpacing.xs,
            child: trailing,
          ),
        if (onAddLocation != null)
          PositionedDirectional(
            start: HikaSpacing.lg + _LabelIcon.size + HikaSpacing.md,
            bottom: 0,
            child: _AddLocation(
              semanticLabel: l10n.addressAddLocationLabel(
                l10n.addressLabelText(saved.address.label),
              ),
              onTap: onAddLocation,
            ),
          ),
      ],
    );
  }
}

extension on PlaceArea {
  /// An area not here yet can be chosen: the cart checks it anyway.
  bool get _canDeliver => switch (this) {
    AreaPending() => true,
    AreaFound(:final area) => area.isOpen,
    AreaMissing() || NoArea() => false,
  };
}

class _Content extends StatelessWidget {
  const _Content({
    required this.saved,
    required this.isCurrent,
    required this.hasTrailing,
  });

  final SavedAddress saved;
  final bool isCurrent;
  final bool hasTrailing;

  // Design values.
  static const _closedOpacity = 0.5;
  static const _feeGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final address = saved.address;
    final opacity = saved.area._canDeliver ? 1.0 : _closedOpacity;
    // The fee goes under the trailing button, the rest stays beside it.
    final besideTrailing = EdgeInsetsDirectional.only(
      end: hasTrailing ? HikaSpacing.minTouchTarget : 0,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.md,
      children: [
        Opacity(
          opacity: opacity,
          child: _LabelIcon(address.label, isCurrent: isCurrent),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: besideTrailing,
                child: Opacity(
                  opacity: opacity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: HikaSpacing.sm,
                        children: [
                          Flexible(
                            child: Text(
                              l10n.addressLabelText(address.label),
                              style: t.title.copyWith(color: c.textPrimary),
                            ),
                          ),
                          if (isCurrent)
                            HikaBadge(
                              label: l10n.addressCurrent,
                              tone: HikaBadgeTone.brand,
                            ),
                        ],
                      ),
                      switch (saved.area) {
                        // One «جار التحميل» is enough: the bar of the fee says it.
                        AreaPending() => const ExcludeSemantics(
                          child: _PendingBar(widthFactor: 0.45),
                        ),
                        AreaFound(:final area) => Text(
                          area.name,
                          style: t.label.copyWith(color: c.textPrimary),
                        ),
                        // The name went with the area.
                        AreaMissing() || NoArea() => const SizedBox.shrink(),
                      },
                      // Cut on the screen, read whole by screen readers.
                      Text(
                        address.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              switch (saved.area) {
                AreaPending() => const Padding(
                  padding: EdgeInsets.only(top: _feeGap),
                  child: _PendingBar(widthFactor: 0.6),
                ),
                AreaFound(:final area) when area.isOpen => Padding(
                  padding: const EdgeInsets.only(top: _feeGap),
                  child: _Fee(area.fee),
                ),
                AreaFound() || AreaMissing() || NoArea() => Padding(
                  padding: besideTrailing.add(
                    const EdgeInsets.only(top: HikaSpacing.xs),
                  ),
                  child: const _ClosedLine(),
                ),
              },
            ],
          ),
        ),
      ],
    );
  }
}

class _LabelIcon extends StatelessWidget {
  const _LabelIcon(this.label, {required this.isCurrent});

  final AddressLabel label;
  final bool isCurrent;

  // Design values.
  static const size = 40.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isCurrent ? c.primaryTint : c.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: HikaIcon(
        switch (label) {
          HomeLabel() => HikaIcons.addressHome,
          WorkLabel() => HikaIcons.work,
          OtherLabel() => HikaIcons.pin,
        },
        size: _iconSize,
        color: isCurrent ? c.primary : c.textSecondary,
      ),
    );
  }
}

/// The fee and the time share a line while they fit.
class _Fee extends StatelessWidget {
  const _Fee(this.fee);

  final AreaFee fee;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = context.textStyles.caption.copyWith(
      color: context.colors.textSecondary,
    );
    return Wrap(
      spacing: HikaSpacing.md,
      children: [
        for (final text in switch (fee) {
          FixedFee(:final amount, :final minutes) => [
            l10n.cartPlaceFee(l10n.money(amount)),
            l10n.addressMinutes(minutes),
          ],
          FeeByPhone() => [l10n.cartPlaceFeeByPhone],
        })
          Text(text, style: style),
      ],
    );
  }
}

class _ClosedLine extends StatelessWidget {
  const _ClosedLine();

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.inline,
      children: [
        Padding(
          // Centers the 16 icon on the first 20-high caption line.
          padding: const EdgeInsets.only(top: 2),
          child: HikaIcon(
            HikaIcons.warning,
            size: _iconSize,
            color: c.warningIcon,
          ),
        ),
        Expanded(
          child: Text(
            AppLocalizations.of(context).addressAreaClosed,
            style: context.textStyles.captionStrong.copyWith(
              color: c.warningFg,
            ),
          ),
        ),
      ],
    );
  }
}

/// In place of one line of text while the area is not known.
class _PendingBar extends StatelessWidget {
  const _PendingBar({required this.widthFactor});

  final double widthFactor;

  /// As high as the line, so the card keeps its height when the text comes.
  static const _lineHeight = 20.0;
  static const _height = 13.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _lineHeight,
    child: HikaShimmer(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: widthFactor,
          child: const SkeletonBox(height: _height),
        ),
      ),
    ),
  );
}

class _AddLocation extends StatelessWidget {
  const _AddLocation({required this.semanticLabel, required this.onTap});

  /// Says which address, unlike the label.
  final String semanticLabel;
  final VoidCallback onTap;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primaryDeep;
    return HikaPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: HikaSpacing.xs,
          children: [
            HikaIcon(HikaIcons.myLocation, size: _iconSize, color: color),
            Text(
              AppLocalizations.of(context).addressAddLocation,
              style: context.textStyles.captionSemibold.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
