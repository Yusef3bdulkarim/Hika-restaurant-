import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_dropdown_field.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/utils/address_rules.dart';
import 'field_note_line.dart';

/// Part 2 of the address form (design `M2-07C-Address`: empty, filled,
/// outrange, far, missing): the field that opens the areas, with what the
/// chosen one means under it.
///
/// An [error] takes the place of everything under the field.
class AddressAreaField extends StatelessWidget {
  const AddressAreaField({
    required this.area,
    required this.isFilled,
    required this.isFar,
    required this.error,
    required this.onTap,
    super.key,
  });

  /// Null leaves the field empty: nothing is chosen, the restaurant removed the
  /// area, or the areas are not here yet.
  final DeliveryArea? area;

  /// Whether the app chose [area] from the location.
  final bool isFilled;

  /// Whether the location is far from [area]. Takes the place of the line of
  /// [isFilled].
  final bool isFar;

  final AreaError? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final area = this.area;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.inline,
      children: [
        HikaDropdownField(
          label: l10n.addressArea,
          value: area?.name,
          errorText: switch (error) {
            AreaError.notChosen || AreaError.missing => l10n.addressAreaMissing,
            AreaError.closed => l10n.addressAreaClosed,
            null => null,
          },
          onTap: onTap,
        ),
        if (area != null && error == null) ...[
          _AreaDelivery(area),
          if (isFar)
            FieldNoteLine.warning(
              l10n.addressFar(area.name),
              message: l10n.addressFarMessage,
            )
          else if (isFilled)
            FieldNoteLine.info(l10n.addressAreaFilled),
        ],
      ],
    );
  }
}

/// What the delivery to the area costs and takes, or why that is not known.
class _AreaDelivery extends StatelessWidget {
  const _AreaDelivery(this.area);

  final DeliveryArea area;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final caption = context.textStyles.caption;
    final l10n = AppLocalizations.of(context);
    if (!area.isOpen) {
      return Text(
        l10n.addressAreaClosed,
        style: caption.copyWith(color: c.warningFg),
      );
    }
    return switch (area.fee) {
      FixedFee(:final amount, :final minutes) => Wrap(
        spacing: HikaSpacing.md,
        children: [
          for (final text in [
            l10n.cartPlaceFee(l10n.money(amount)),
            l10n.addressMinutes(minutes),
          ])
            Text(text, style: caption.copyWith(color: c.textSecondary)),
        ],
      ),
      FeeByPhone() => InlineAlert(
        tone: InlineAlertTone.neutral,
        title: l10n.addressAreaByPhone(area.name),
      ),
    };
  }
}
