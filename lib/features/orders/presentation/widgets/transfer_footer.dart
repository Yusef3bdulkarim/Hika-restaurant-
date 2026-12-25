import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';

/// The bar at the bottom of the transfer page (designs `M5-18-Empty`,
/// `-Uploaded`, `-Sending`): «إرسال الإيصال» with the [amount] at its end.
///
/// Off with «يرجى رفع صورة الإيصال أولا» under it until [isPictureUploaded]
/// (plan 08 X19). While [isSending] the spinner with «جار إرسال الإيصال»
/// takes the place of the label and the amount, and no tap works (X22).
class TransferFooter extends StatelessWidget {
  const TransferFooter({
    required this.amount,
    required this.isPictureUploaded,
    required this.isSending,
    required this.onSend,
    super.key,
  });

  /// What the customer transfers, in pounds.
  final int amount;

  /// The picture of the receipt is on the server.
  final bool isPictureUploaded;

  /// The receipt is on its way.
  final bool isSending;

  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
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
          label: l10n.receiptSend,
          price: l10n.money(amount),
          size: HikaButtonSize.large,
          isLoading: isSending,
          loadingLabel: l10n.receiptSending,
          disabledReason: l10n.receiptFirst,
          // The spinner takes no tap, but keeps the color of a button that is on.
          onPressed: isPictureUploaded || isSending ? onSend : null,
        ),
      ),
    );
  }
}
