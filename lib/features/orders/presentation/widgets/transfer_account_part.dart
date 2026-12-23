import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_fonts.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/order_payment.dart';
import 'copy_button.dart';

/// Step 1 of the transfer page (designs `M5-18-Transfer`, `M5-18-InstaPay`,
/// `M5-18-InstaPayNoLink`): the amount and the account to transfer to, each
/// with «نسخ» (plan 08 X7), and «فتح InstaPay» when the InstaPay account has
/// a link (X8). The page gives the side margins.
class TransferAccountPart extends StatelessWidget {
  const TransferAccountPart({
    required this.amount,
    required this.account,
    required this.onOpenInstapay,
    super.key,
  });

  /// What the customer transfers, in pounds.
  final int amount;
  final TransferAccount account;

  /// «فتح InstaPay»: the page opens the link of [account] outside the app.
  final VoidCallback onOpenInstapay;

  // Design values, off the 4 scale.
  static const _hintGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = this.account;
    final (method, methodIcon) = switch (account) {
      VodafoneCashAccount() => (l10n.payVodafone, HikaIcons.mobileWallet),
      InstapayAccount() => (l10n.payInstapay, HikaIcons.transfer),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TransferStepTitle(
          number: 1,
          title: l10n.transferStep,
          trailing: _MethodMark(icon: methodIcon, label: method),
        ),
        _AmountCard(amount: amount),
        const SizedBox(height: HikaSpacing.md),
        switch (account) {
          VodafoneCashAccount(:final number, :final name) => _AccountCard(
            label: l10n.transferWallet,
            value: phoneGroups(number),
            owner: name,
            copyText: number,
            copyLabel: l10n.transferCopyWalletLabel,
          ),
          InstapayAccount(:final address, :final name) => _AccountCard(
            label: l10n.transferInstapay,
            value: address,
            owner: name,
            copyText: address,
            copyLabel: l10n.transferCopyInstapayLabel,
          ),
        },
        const SizedBox(height: _hintGap),
        const _SameAmountHint(),
        if (account case InstapayAccount(link: _?)) ...[
          const SizedBox(height: HikaSpacing.md),
          HikaButton.secondary(
            label: l10n.transferOpenInstapay,
            icon: HikaIcons.external,
            onPressed: onOpenInstapay,
          ),
        ],
      ],
    );
  }
}

/// The title of a step of the transfer page: its number in a dark circle,
/// then the title, and [trailing] at the end. Step 2 has one too.
class TransferStepTitle extends StatelessWidget {
  const TransferStepTitle({
    required this.number,
    required this.title,
    this.trailing,
    super.key,
  });

  final int number;
  final String title;
  final Widget? trailing;

  // Design values, off the 4 scale.
  static const _padding = EdgeInsets.only(top: 20, bottom: 10);
  static const _gap = 10.0;
  static const _badgeSize = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trailing = this.trailing;
    return Padding(
      padding: _padding,
      child: Row(
        spacing: _gap,
        children: [
          ExcludeSemantics(
            child: Container(
              width: _badgeSize,
              height: _badgeSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.textPrimary,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$number',
                style: context.textStyles.labelStrong.copyWith(
                  color: c.onPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.textStyles.title.copyWith(color: c.textPrimary),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The icon of the transfer method in a white circle, read as its name.
class _MethodMark extends StatelessWidget {
  const _MethodMark({required this.icon, required this.label});

  final HikaIcons icon;
  final String label;

  // Design values.
  static const _size = 40.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      image: true,
      label: label,
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          border: Border.all(color: c.border),
        ),
        child: HikaIcon(icon, size: _iconSize, color: c.textPrimary),
      ),
    );
  }
}

/// «المبلغ المطلوب تحويله» with the amount, big, and «نسخ».
class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.amount});

  final int amount;

  // Design values, off the 4 scale: 20 at the start, 4 at the end so the
  // copy button reaches the edge.
  static const _padding = EdgeInsetsDirectional.fromSTEB(20, 16, 4, 16);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: _ValueRow(
        copy: CopyButton(
          text: '$amount',
          semanticLabel: l10n.transferCopyAmountLabel,
        ),
        children: [
          _Label(l10n.transferAmount),
          Text(
            l10n.money(amount),
            style: context.textStyles.display.copyWith(
              fontFamily: HikaFonts.readex,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The wallet number or the InstaPay address, the name it is under, and
/// «نسخ». [value] is read left to right and wraps when it is long.
class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.label,
    required this.value,
    required this.owner,
    required this.copyText,
    required this.copyLabel,
  });

  final String label;

  /// As shown: the number in groups, or the address.
  final String value;
  final String owner;
  final String copyText;
  final String copyLabel;

  // Design values, off the 4 scale: 4 at the end so the copy button
  // reaches the edge.
  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 12, 4, 12);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.md),
        border: Border.all(color: c.border),
      ),
      child: _ValueRow(
        copy: CopyButton(text: copyText, semanticLabel: copyLabel),
        children: [
          _Label(label),
          Text(
            value,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: context.textStyles.h3.copyWith(color: c.textPrimary),
          ),
          Text(
            l10n.transferOwner(owner),
            style: context.textStyles.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The texts of a card, then its copy button.
class _ValueRow extends StatelessWidget {
  const _ValueRow({required this.children, required this.copy});

  final List<Widget> children;
  final Widget copy;

  // Design values, off the 4 scale.
  static const _textGap = 2.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: HikaSpacing.sm,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _textGap,
            children: children,
          ),
        ),
        copy,
      ],
    );
  }
}

/// The small gray label over a value.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.textStyles.label.copyWith(
        color: context.colors.textSecondary,
      ),
    );
  }
}

/// «التحويل بالمبلغ نفسه يسرع المراجعة» with the info icon.
class _SameAmountHint extends StatelessWidget {
  const _SameAmountHint();

  // Design values, off the 4 scale.
  static const _iconSize = 16.0;
  static const _iconTop = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.inline,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _iconTop),
          child: HikaIcon(
            HikaIcons.info,
            size: _iconSize,
            color: c.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            AppLocalizations.of(context).transferSameAmount,
            style: context.textStyles.caption.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}
