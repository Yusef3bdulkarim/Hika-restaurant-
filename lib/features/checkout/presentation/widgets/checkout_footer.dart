import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../bloc/order_send_bloc.dart';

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
///
/// [send] takes the place of [kind] while an order is on its way or has no
/// sure answer (design `M5-16-Checkout`: sending, cnetcheck, cnetfail; P3):
/// the spinner with «جار إرسال الطلب» or «جار التأكد», no tap · «إعادة
/// المحاولة» with no price when nobody knows that the order arrived. The
/// spinner stays while an arrived order replaces the page.
class CheckoutFooter extends StatelessWidget {
  const CheckoutFooter({
    required this.kind,
    required this.total,
    required this.isBusy,
    required this.isEnabled,
    required this.onTap,
    this.send = const OrderSendIdle(),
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

  /// The order of this page, as `OrderSendBloc` tells it.
  final OrderSendState send;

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
        child: switch (send) {
          OrderSending() || OrderSendArrived() => _sending(l10n.orderSending),
          OrderSendChecking() => _sending(l10n.orderChecking),
          OrderSendUnknown() || OrderSendMissing() => HikaButton.primary(
            label: l10n.retry,
            size: HikaButtonSize.large,
            isLoading: isBusy,
            onPressed: isEnabled ? onTap : null,
          ),
          OrderSendIdle() ||
          OrderSendRejected() ||
          OrderSendChanged() ||
          OrderSendRefused() => HikaButton.primary(
            label: _labelOf(l10n),
            price: total == null ? null : l10n.money(total),
            size: HikaButtonSize.large,
            isLoading: isBusy,
            onPressed: isEnabled ? onTap : null,
          ),
        },
      ),
    );
  }

  String _labelOf(AppLocalizations l10n) => switch (kind) {
    CheckoutFooterKind.confirm => l10n.checkoutConfirm,
    CheckoutFooterKind.toTransfer => l10n.checkoutToTransfer,
    CheckoutFooterKind.backToCart => l10n.checkoutBackToCart,
  };

  /// The spinner with [text] in place of the label and the price: no tap.
  Widget _sending(String text) => HikaButton.primary(
    label: text,
    size: HikaButtonSize.large,
    isLoading: true,
    loadingLabel: text,
    onPressed: onTap,
  );
}
