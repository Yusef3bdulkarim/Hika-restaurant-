import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../domain/entities/delivery_place.dart';
import '../bloc/addresses_bloc.dart';
import '../bloc/delivery_place_bloc.dart';
import 'address_card.dart';

/// What the customer chose in [showPlaceSheet].
sealed class PlaceSheetResult {
  const PlaceSheetResult();
}

/// A saved address that was not the delivery place when it was tapped.
final class PlaceAddressPicked extends PlaceSheetResult {
  const PlaceAddressPicked(this.place);

  final AddressPlace place;
}

/// «إضافة عنوان جديد».
final class PlaceAddNew extends PlaceSheetResult {
  const PlaceAddNew();
}

/// «اختيار المنطقة فقط».
final class PlaceAreaOnly extends PlaceSheetResult {
  const PlaceAreaOnly();
}

/// Lets the customer pick a saved address to deliver to (design
/// `M5-15-Place`), add one, or choose an area alone.
///
/// The sheet is closed when it returns, and the caller acts on the result.
/// Null when it was closed without a choice, or on the current address.
///
/// The cards follow the live list while it is open. With no address left, the
/// buttons stay. Without [offersAreaOnly] there is no «اختيار المنطقة فقط»:
/// an order needs a full address. Needs the [AddressesBloc],
/// [DeliveryPlaceBloc] and [AppConfigBloc] of the app.
Future<PlaceSheetResult?> showPlaceSheet(
  BuildContext context, {
  bool offersAreaOnly = true,
}) => showHikaBottomSheet<PlaceSheetResult>(
  // Over the bottom nav too, which is outside the navigator of the tab.
  Navigator.of(context, rootNavigator: true).context,
  title: AppLocalizations.of(context).placeTitle,
  bottom: _Buttons(offersAreaOnly: offersAreaOnly),
  child: const _Cards(),
);

/// Closes the sheet of [context] with [result]. A second quick tap does
/// nothing: it would pop the page under the sheet.
void _close(BuildContext context, [PlaceSheetResult? result]) {
  if (ModalRoute.isCurrentOf(context) != true) return;
  Navigator.of(context).pop(result);
}

/// The addresses, oldest first.
class _Cards extends StatelessWidget {
  const _Cards();

  // Design values, off the 4 scale.
  static const _gap = 10.0;
  static const _bottomPadding = 14.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      HikaSpacing.screenMargin,
      0,
      HikaSpacing.screenMargin,
      _bottomPadding,
    ),
    child: Semantics(
      role: SemanticsRole.radioGroup,
      label: AppLocalizations.of(context).placeTitle,
      container: true,
      explicitChildNodes: true,
      child: BlocSelector<AddressesBloc, AddressesState, List<SavedAddress>>(
        selector: (state) => state.addresses,
        builder: (context, addresses) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            for (final saved in addresses)
              _Card(saved, key: ValueKey(saved.address.id)),
          ],
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card(this.saved, {super.key});

  final SavedAddress saved;

  @override
  Widget build(BuildContext context) {
    final address = saved.address;
    return BlocSelector<DeliveryPlaceBloc, DeliveryPlaceState, bool>(
      selector: (state) => switch (state.place) {
        AddressPlace(:final addressId) => addressId == address.id,
        AreaPlace() || NoPlace() => false,
      },
      builder: (context, isCurrent) => AddressCard(
        saved: saved,
        isCurrent: isCurrent,
        onTap: () => _close(
          context,
          isCurrent
              ? null
              : PlaceAddressPicked(
                  AddressPlace(addressId: address.id, areaId: address.areaId),
                ),
        ),
      ),
    );
  }
}

/// «إضافة عنوان جديد», off at the limit of the config with the reason over it
/// (design `M5-15-Place-Limit`), and «اختيار المنطقة فقط», always on, when it
/// is offered.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.offersAreaOnly});

  final bool offersAreaOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = context.select<AddressesBloc, int>(
      (bloc) => bloc.state.addresses.length,
    );
    final limit = context.select<AppConfigBloc, int?>(
      (bloc) => switch (bloc.state) {
        AppConfigLoaded(:final config) => config.maxAddresses,
        _ => null,
      },
    );
    // With no number only the server knows, and it says so on save.
    final isFull = limit != null && count >= limit;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: HikaSpacing.inline,
      children: [
        if (isFull)
          Text(
            l10n.placeLimit(limit),
            textAlign: TextAlign.center,
            style: context.textStyles.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        HikaButton.secondary(
          label: l10n.placeAddNew,
          icon: HikaIcons.plus,
          size: HikaButtonSize.large,
          onPressed: isFull ? null : () => _close(context, const PlaceAddNew()),
        ),
        if (offersAreaOnly)
          HikaButton.text(
            label: l10n.placeAreaOnly,
            onPressed: () => _close(context, const PlaceAreaOnly()),
          ),
      ],
    );
  }
}
