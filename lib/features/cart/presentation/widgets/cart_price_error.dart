import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/inline_alert.dart';

/// The server could not price the cart (design `M5-15-Cart`, priceerror): the
/// prices on the screen are the last known ones, and [onRetry] asks again.
class CartPriceError extends StatelessWidget {
  const CartPriceError({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InlineAlert(
      tone: InlineAlertTone.error,
      title: l10n.cartPriceErrorTitle,
      message: l10n.cartPriceErrorMessage,
      actionLabel: l10n.retry,
      onAction: onRetry,
    );
  }
}
