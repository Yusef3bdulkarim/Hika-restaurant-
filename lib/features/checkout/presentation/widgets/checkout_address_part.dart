import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../address/domain/entities/address.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../address/domain/entities/delivery_place.dart';
import '../../../address/presentation/bloc/delivery_place_bloc.dart';
import '../../../address/presentation/widgets/address_card.dart'
    show AddressLabelText;
import '../../domain/entities/checkout_options.dart';

/// Where a delivery order goes, under its title (design `M5-16-Checkout`:
/// full, firsttime, areaonly, missing, outrange, carea).
///
/// A chosen address: its name, area and description with «تغيير». No place:
/// the add card, which opens the choice when there are saved addresses (P2).
/// An area alone: the area, its fee and «إكمال العنوان». An area whose fee is
/// told by phone gets a note under the card; one that is closed or removed
/// gets the alert over it, and the card stays. [isMissing] puts a red border
/// and «أضف عنوان التوصيل» under the add and the area cards.
///
/// Gray bars until the area is known. The widget decides nothing: it draws
/// what it is given.
class CheckoutAddressPart extends StatelessWidget {
  const CheckoutAddressPart({
    required this.state,
    required this.placeState,
    required this.hasSavedAddresses,
    required this.isMissing,
    required this.onChange,
    required this.onAdd,
    required this.onComplete,
    required this.onPickup,
    super.key,
  });

  /// The chosen place with its live address and area.
  final DeliveryPlaceState state;

  /// What the checkout knows about the place, null until its times are worked
  /// out. A closed, missing or by-phone word counts next to the live area.
  final PlaceState? placeState;

  /// With saved addresses, no place opens the choice instead of the form.
  final bool hasSavedAddresses;

  /// The confirm button was tapped with no address.
  final bool isMissing;

  /// Opens «التوصيل إلى» to choose or change the address.
  final VoidCallback onChange;

  /// Opens the form for a first address.
  final VoidCallback onAdd;

  /// Opens the form with the chosen area filled in.
  final VoidCallback onComplete;

  /// Pickup instead, from the alert of a stopped area.
  final VoidCallback onPickup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final live = _LiveArea.of(state, placeState);
    final liveName = live.name;
    final (card, takesMissing) = _card(l10n, live);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.checkoutAddress),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (live.isStopped) ...[
                InlineAlert(
                  tone: InlineAlertTone.warning,
                  title: liveName == null
                      ? l10n.addressAreaClosed
                      : l10n.cartAreaClosed(liveName),
                  actionLabel: l10n.checkoutAddressChange,
                  onAction: onChange,
                  secondaryActionLabel: l10n.areaPickup,
                  onSecondaryAction: onPickup,
                ),
                const SizedBox(height: HikaSpacing.md),
              ],
              card,
              if (live.isByPhone && liveName != null) ...[
                const SizedBox(height: HikaSpacing.sm),
                InlineAlert(
                  tone: InlineAlertTone.neutral,
                  title: l10n.addressAreaByPhone(liveName),
                ),
              ],
              if (isMissing && takesMissing) ...[
                const SizedBox(height: HikaSpacing.inline),
                const _MissingLine(),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The card, and whether the missing mark goes on it.
  (Widget, bool) _card(AppLocalizations l10n, _LiveArea live) {
    final addCard = _AddCard(
      title: hasSavedAddresses
          ? l10n.checkoutAddressChoose
          : l10n.checkoutAddressAdd,
      isMissing: isMissing,
      onTap: hasSavedAddresses ? onChange : onAdd,
    );
    return switch (state) {
      DeliveryPlaceState(isReady: false) => (const _PendingCard(), false),
      DeliveryPlaceState(place: NoPlace()) => (addCard, true),
      // The area went: nothing of it is left to draw.
      DeliveryPlaceState(place: AreaPlace()) when live.isRemoved => (
        addCard,
        true,
      ),
      DeliveryPlaceState(place: AreaPlace(), area: AreaFound(:final area)) => (
        _AreaCard(area: area, isMissing: isMissing, onComplete: onComplete),
        true,
      ),
      DeliveryPlaceState(place: AreaPlace()) => (const _PendingCard(), false),
      DeliveryPlaceState(place: AddressPlace(), :final address, :final area) =>
        (
          _AddressCard(
            address: address,
            area: area,
            areaName: live.name,
            onChange: onChange,
          ),
          false,
        ),
    };
  }
}

/// The live area of the place, with the server's word when it is here.
final class _LiveArea {
  const _LiveArea({
    required this.name,
    required this.isRemoved,
    required this.isStopped,
    required this.isByPhone,
  });

  const _LiveArea.none()
    : name = null,
      isRemoved = false,
      isStopped = false,
      isByPhone = false;

  factory _LiveArea.of(DeliveryPlaceState state, PlaceState? placeState) {
    if (!state.isReady || state.place is NoPlace) return const _LiveArea.none();
    final area = switch (state.area) {
      AreaFound(:final area) => area,
      NoArea() || AreaPending() || AreaMissing() => null,
    };
    final isRemoved =
        state.area is AreaMissing || placeState == PlaceState.missing;
    final isClosed =
        (area != null && !area.isOpen) || placeState == PlaceState.closed;
    final isStopped = isRemoved || isClosed;
    return _LiveArea(
      name: isRemoved ? null : area?.name,
      isRemoved: isRemoved,
      isStopped: isStopped,
      // The area card says it in its fee line: the note is for an address.
      isByPhone:
          !isStopped &&
          state.place is AddressPlace &&
          area != null &&
          (area.fee is FeeByPhone || placeState == PlaceState.byPhone),
    );
  }

  /// Null when the area is not known, or was removed.
  final String? name;

  /// The restaurant removed the area.
  final bool isRemoved;

  /// Closed or removed: the alert shows.
  final bool isStopped;

  /// An address in an open area whose fee is told by phone: the note shows.
  final bool isByPhone;
}

/// The white card around every variant. [isMissing] paints the red border
/// over the padding, so the content stays in place.
class _CardFrame extends StatelessWidget {
  const _CardFrame({
    required this.padding,
    required this.child,
    this.isMissing = false,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;
  final bool isMissing;

  // Design value.
  static const _missingBorder = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: isMissing
            ? Border.all(color: c.errorFg, width: _missingBorder)
            : Border.all(color: c.border),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// The tinted circle with the pin, or the icon of the address.
class _Circle extends StatelessWidget {
  const _Circle(this.icon);

  final HikaIcons icon;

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
      child: HikaIcon(icon, size: _iconSize, color: c.primary),
    );
  }
}

/// No address yet (`firsttime`, `missing`): the whole card taps.
class _AddCard extends StatelessWidget {
  const _AddCard({
    required this.title,
    required this.isMissing,
    required this.onTap,
  });

  final String title;
  final bool isMissing;
  final VoidCallback onTap;

  // Design values.
  static const _verticalPadding = 14.0;
  static const _chevronSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => _CardFrame(
        isMissing: isMissing,
        padding: const EdgeInsetsDirectional.fromSTEB(
          HikaSpacing.lg,
          _verticalPadding,
          HikaSpacing.md,
          _verticalPadding,
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            const _Circle(HikaIcons.pin),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.title.copyWith(color: c.textPrimary)),
                  Text(
                    AppLocalizations.of(context).checkoutAddressAddHint,
                    style: t.caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            HikaIcon(
              HikaIcons.seeAll,
              size: _chevronSize,
              color: c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// An area alone (`areaonly`): its name, fee and «إكمال العنوان».
class _AreaCard extends StatelessWidget {
  const _AreaCard({
    required this.area,
    required this.isMissing,
    required this.onComplete,
  });

  final DeliveryArea area;
  final bool isMissing;
  final VoidCallback onComplete;

  // Design value.
  static const _verticalPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    return _CardFrame(
      isMissing: isMissing,
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.lg,
        vertical: _verticalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          Row(
            spacing: HikaSpacing.md,
            children: [
              const _Circle(HikaIcons.pin),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      area.name,
                      style: t.title.copyWith(color: c.textPrimary),
                    ),
                    Text(switch (area.fee) {
                      FixedFee(:final amount) => l10n.cartPlaceFee(
                        l10n.money(amount),
                      ),
                      FeeByPhone() => l10n.cartPlaceFeeByPhone,
                    }, style: t.caption.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          HikaButton.secondary(
            label: l10n.checkoutAddressComplete,
            onPressed: onComplete,
          ),
        ],
      ),
    );
  }
}

/// A saved address (`full`, `outrange`, `carea`): its name, area and
/// description, with «تغيير» at the end. An [address] not here yet shows the
/// area name only (Q7).
class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.area,
    required this.areaName,
    required this.onChange,
  });

  final Address? address;
  final PlaceArea area;

  /// Null when the area is not known, or was removed.
  final String? areaName;
  final VoidCallback onChange;

  // Design values. The touch target of «تغيير» reaches into the top padding,
  // so its text sits on the line of the name.
  static const _verticalPadding = 14.0;
  static const _linkReach = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final address = this.address;
    final areaName = this.areaName;
    final titleStyle = t.title.copyWith(color: c.textPrimary);

    return _CardFrame(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.lg,
        _verticalPadding - _linkReach,
        HikaSpacing.xs,
        _verticalPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.md,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _linkReach),
            child: _Circle(switch (address?.label) {
              HomeLabel() => HikaIcons.addressHome,
              WorkLabel() => HikaIcons.work,
              OtherLabel() || null => HikaIcons.pin,
            }),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: _linkReach),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: address == null
                    ? [
                        if (areaName == null)
                          const _PendingBar(widthFactor: 0.45)
                        else
                          Text(areaName, style: titleStyle),
                      ]
                    : [
                        Text(
                          l10n.addressLabelText(address.label),
                          style: titleStyle,
                        ),
                        if (areaName != null)
                          Text(
                            areaName,
                            style: t.label.copyWith(color: c.textPrimary),
                          )
                        else if (area is AreaPending)
                          const _PendingBar(widthFactor: 0.45),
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
          _ChangeLink(onTap: onChange),
        ],
      ),
    );
  }
}

/// «تغيير», read as «تغيير عنوان التوصيل».
class _ChangeLink extends StatelessWidget {
  const _ChangeLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HikaPressable(
      onTap: onTap,
      semanticLabel: l10n.checkoutAddressChangeLabel,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              l10n.cartPlaceChange,
              style: context.textStyles.labelStrong.copyWith(
                color: context.colors.primaryDeep,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The card while the place or its area is not known yet.
class _PendingCard extends StatelessWidget {
  const _PendingCard();

  // Design value.
  static const _verticalPadding = 14.0;

  @override
  Widget build(BuildContext context) => const _CardFrame(
    padding: EdgeInsets.symmetric(
      horizontal: HikaSpacing.lg,
      vertical: _verticalPadding,
    ),
    child: Row(
      spacing: HikaSpacing.md,
      children: [
        _Circle(HikaIcons.pin),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PendingBar(widthFactor: 0.45),
              _PendingBar(widthFactor: 0.6),
            ],
          ),
        ),
      ],
    ),
  );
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

/// «أضف عنوان التوصيل» under the card (`missing`), announced when it appears.
class _MissingLine extends StatelessWidget {
  const _MissingLine();

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.inline,
        children: [
          Padding(
            // Centers the 16 icon on the first 20-high caption line.
            padding: const EdgeInsets.only(top: 2),
            child: HikaIcon(HikaIcons.error, size: _iconSize, color: c.errorFg),
          ),
          Expanded(
            child: Text(
              AppLocalizations.of(context).checkoutAddressMissing,
              style: context.textStyles.captionStrong.copyWith(
                color: c.errorFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
