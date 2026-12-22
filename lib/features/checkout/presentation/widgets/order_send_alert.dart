import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_spinner.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../bloc/order_send_bloc.dart';

/// The alert over the bill while an order has no sure answer (design
/// `M5-16-Checkout`: cnetcheck, cnetfail; P3), with the gap under it:
///
/// - checking → gray, with a spinner: «جار التأكد من وصول طلبك»
/// - unknown → gray: «لا يوجد اتصال بالإنترنت» and when the app checks
/// - missing → red: «لم يصل الطلب» and that nothing was charged
///
/// Any other state has no alert → nothing. Read by screen readers when it
/// appears.
class OrderSendAlert extends StatelessWidget {
  const OrderSendAlert({required this.state, super.key});

  final OrderSendState state;

  // Design value: the gap under the alert, to the card.
  static const _gap = HikaSpacing.md;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alert = switch (state) {
      OrderSendChecking() => _CheckingAlert(l10n.orderCheckingTitle),
      OrderSendUnknown() => InlineAlert(
        tone: InlineAlertTone.neutral,
        icon: HikaIcons.offline,
        title: l10n.offlineTitle,
        message: l10n.orderUnknownMessage,
      ),
      OrderSendMissing() => InlineAlert(
        tone: InlineAlertTone.error,
        title: l10n.orderMissingTitle,
        message: l10n.orderMissingMessage,
      ),
      OrderSendIdle() ||
      OrderSending() ||
      OrderSendRejected() ||
      OrderSendChanged() ||
      OrderSendRefused() ||
      OrderSendArrived() => null,
    };
    if (alert == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: _gap),
      child: alert,
    );
  }
}

/// The gray alert of `cnetcheck`: a spinner in place of the icon, which
/// [InlineAlert] does not take. Same box as its neutral tone.
class _CheckingAlert extends StatelessWidget {
  const _CheckingAlert(this.title);

  final String title;

  // Design values, as in [InlineAlert].
  static const _iconSize = 20.0;
  static const _horizontalPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: HikaSpacing.md,
        ),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.md,
          children: [
            HikaSpinner(size: _iconSize, color: c.textSecondary),
            Expanded(
              child: Text(
                title,
                style: context.textStyles.labelStrong.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
