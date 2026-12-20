import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../address/presentation/bloc/delivery_place_bloc.dart';

/// Tells that the restaurant stopped delivering to the chosen area (design
/// `M5-15-Cart`, areaclosed), and [onChange] opens the areas. Any other [area]
/// gets nothing.
class CartAreaClosedAlert extends StatelessWidget {
  const CartAreaClosedAlert({
    required this.area,
    required this.onChange,
    super.key,
  });

  final PlaceArea area;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (area) {
      AreaFound(:final area) when !area.isOpen => InlineAlert(
        tone: InlineAlertTone.warning,
        title: l10n.cartAreaClosed(area.name),
        message: l10n.cartAreaClosedMessage,
        actionLabel: l10n.cartAreaChange,
        onAction: onChange,
      ),
      AreaFound() ||
      NoArea() ||
      AreaPending() ||
      AreaMissing() => const SizedBox.shrink(),
    };
  }
}
