import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';

/// What the fixed button says.
enum CheckoutFooterKind {
  /// «تأكيد الطلب»: the order is paid in cash.
  confirm,

  /// «متابعة إلى التحويل»: the order is paid by a transfer.
  toTransfer,

  /// «العودة إلى السلة»: every item is sold out (callout, Q28).
  backToCart,
}

/// The bar at the bottom of the checkout page (design `M5-16-Checkout`: full,
/// transfer, callout; Q24, Q28): one button with the total at its end.
///
/// [isBusy] shows the spinner and takes no tap: an order never goes out with a
/// total that was not on the screen. The widget decides nothing: it draws
/// what it is given.
class CheckoutFooter extends StatelessWidget {
  const CheckoutFooter({
    required this.kind,
    required this.total,
    required this.isBusy,
    required this.isEnabled,
    required this.onTap,
    super.key,
  });

  final CheckoutFooterKind kind;

  /// What the customer pays, at the end of the button. Null when there is no
  /// total to show.
  final int? total;

  /// The bill or the times are on their way.
  final bool isBusy;

  /// False turns the button off.
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final total = this.total;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.lg,
        vertical: HikaSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: HikaButton.primary(
          label: switch (kind) {
            CheckoutFooterKind.confirm => l10n.checkoutConfirm,
            CheckoutFooterKind.toTransfer => l10n.checkoutToTransfer,
            CheckoutFooterKind.backToCart => l10n.checkoutBackToCart,
          },
          price: total == null ? null : l10n.money(total),
          size: HikaButtonSize.large,
          isLoading: isBusy,
          onPressed: isEnabled ? onTap : null,
        ),
      ),
    );
  }
}
