import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_radio_card.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../bloc/checkout_bloc.dart';

/// How the order is paid, under its title (design `M5-16-Checkout`: transfer,
/// transferoff, outrangepay; Q3, Q22).
///
/// Radio cards «الدفع نقدا», «Vodafone Cash» and «InstaPay», in this order.
/// Only the transfer methods the restaurant switched on are shown; none on,
/// or times that could not come → cash alone. A transfer that cannot be paid
/// ([transferBlock]) turns the two transfer cards off with the reason under
/// them. A transfer that the `changed` answer of the order took away
/// ([transferLost]) puts its alert over the cards (P4); a fee told by phone
/// now has none (Z15). Two gray cards while the times load the first time.
/// The widget decides nothing: it draws what it is given.
class CheckoutPaymentPart extends StatelessWidget {
  const CheckoutPaymentPart({
    required this.method,
    required this.options,
    required this.times,
    required this.payment,
    required this.transferBlock,
    required this.onChosen,
    this.transferLost,
    super.key,
  });

  /// Delivery or pickup: where the cash is paid.
  final CheckoutMethod method;

  /// What can be chosen, null while the times of this method and area never
  /// came: [times] says why.
  final CheckoutOptions? options;
  final CheckoutLoad times;

  /// The method the customer pays with.
  final PaymentMethod payment;

  /// Why the transfer cards are off, from the bloc; null when they can be
  /// chosen.
  final TransferLostReason? transferBlock;

  /// A tap on a card that is on.
  final ValueChanged<PaymentMethod> onChosen;

  /// The transfer the last `changed` answer took away, with the method that
  /// was sent: from `CheckoutState.changes` while they are shown (Z16).
  /// Null when there is none.
  final ({TransferLostReason reason, PaymentMethod method})? transferLost;

  /// The transfer methods, in the order of the design.
  static const _transfers = [
    PaymentMethod.vodafoneCash,
    PaymentMethod.instapay,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = this.options;
    final transfers = [
      for (final transfer in _transfers)
        if (options != null && options.transfers.contains(transfer)) transfer,
    ];
    final reason = transfers.isEmpty
        ? null
        : switch (transferBlock) {
            TransferLostReason.time => l10n.payCashOnlyTime,
            TransferLostReason.byPhone => l10n.payCashOnlyArea,
            // A method that is off is not shown at all: nothing to say.
            TransferLostReason.methodOff || null => null,
          };
    // The bloc never says ready with nothing: the bars are what is left.
    final isLoading =
        options == null &&
        (times == CheckoutLoad.loading || times == CheckoutLoad.ready);
    final lostText = _lostTextOf(l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.checkoutPayment),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lostText != null) ...[
                InlineAlert(tone: InlineAlertTone.warning, title: lostText),
                const SizedBox(height: HikaSpacing.md),
              ],
              Semantics(
                role: SemanticsRole.radioGroup,
                label: l10n.checkoutPayment,
                container: true,
                explicitChildNodes: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HikaSpacing.sm,
                  children: [
                    HikaRadioCard(
                      title: l10n.payCash,
                      subtitle: switch (method) {
                        CheckoutMethod.delivery => l10n.payCashCourier,
                        CheckoutMethod.pickup => l10n.payCashBranch,
                      },
                      icon: HikaIcons.cash,
                      selected: payment == PaymentMethod.cash,
                      onTap: () => onChosen(PaymentMethod.cash),
                    ),
                    if (isLoading)
                      const _TransferSkeleton()
                    else
                      for (final transfer in transfers)
                        HikaRadioCard(
                          title: switch (transfer) {
                            PaymentMethod.vodafoneCash => l10n.payVodafone,
                            PaymentMethod.instapay => l10n.payInstapay,
                            PaymentMethod.cash => l10n.payCash,
                          },
                          subtitle: l10n.payTransferHint,
                          icon: switch (transfer) {
                            PaymentMethod.vodafoneCash =>
                              HikaIcons.mobileWallet,
                            PaymentMethod.instapay => HikaIcons.transfer,
                            PaymentMethod.cash => HikaIcons.cash,
                          },
                          selected: payment == transfer,
                          onTap: reason == null
                              ? () => onChosen(transfer)
                              : null,
                        ),
                  ],
                ),
              ),
              if (reason != null) ...[
                const SizedBox(height: HikaSpacing.sm),
                _ReasonLine(reason),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The alert of [transferLost]: no time, or the method switched off. Null
  /// for an area told by phone now, which the note under the address says
  /// (Z15), and when nothing was lost.
  String? _lostTextOf(AppLocalizations l10n) => switch (transferLost) {
    null => null,
    (reason: TransferLostReason.time, method: _) => l10n.changeTransferTime,
    (reason: TransferLostReason.byPhone, method: _) => null,
    (reason: TransferLostReason.methodOff, :final method) => switch (method) {
      PaymentMethod.vodafoneCash => l10n.changeTransferOff(l10n.payVodafone),
      PaymentMethod.instapay => l10n.changeTransferOff(l10n.payInstapay),
      // Cash is never a lost transfer: nothing to say.
      PaymentMethod.cash => null,
    },
  };
}

/// The two transfer cards while the times load (Q3): two gray cards as high
/// as a card with its icon. Screen readers hear one «جار التحميل».
class _TransferSkeleton extends StatelessWidget {
  const _TransferSkeleton();

  /// A radio card with its 40 icon circle and 14 over and under it.
  static const _cardHeight = 68.0;

  @override
  Widget build(BuildContext context) => const HikaShimmer(
    child: Column(
      spacing: HikaSpacing.sm,
      children: [
        SkeletonBox(height: _cardHeight, radius: HikaRadii.md),
        SkeletonBox(height: _cardHeight, radius: HikaRadii.md),
      ],
    ),
  );
}

/// Why the transfer cards are off, under them (`transferoff`, `outrangepay`).
class _ReasonLine extends StatelessWidget {
  const _ReasonLine(this.text);

  final String text;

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
            HikaIcons.info,
            size: _iconSize,
            color: c.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: context.textStyles.captionStrong.copyWith(
              color: c.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
