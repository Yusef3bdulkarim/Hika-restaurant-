import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/checkout_draft.dart';
import '../bloc/checkout_bloc.dart';

/// The phone of this order, under its title (design `M5-16-Checkout`: full,
/// pickup; P4, Q19-Q21).
///
/// One card: the number in groups «0112 345 6789» with «تغيير» at the end,
/// and under the card who calls it. A gray bar while the account phone is
/// read; «أضف رقم التواصل» with «إضافة» when it could not be read and no
/// number was chosen. The widget decides nothing: it draws what it is given.
class CheckoutPhonePart extends StatelessWidget {
  const CheckoutPhonePart({
    required this.method,
    required this.accountPhone,
    required this.phone,
    required this.onChange,
    required this.onAdd,
    super.key,
  });

  /// Delivery or pickup: who calls the number.
  final CheckoutMethod method;

  /// Where the reading of the account phone stands.
  final AccountPhone accountPhone;

  /// The phone of the order, null until one is known.
  final String? phone;

  /// Opens the phone sheet from «تغيير».
  final VoidCallback onChange;

  /// Adds a number when the account phone is not known, from «إضافة».
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = phone ?? _accountPhoneOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.checkoutPhone),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (shown != null)
                _NumberCard(phone: shown, onChange: onChange)
              else if (accountPhone is AccountPhonePending)
                const _PendingCard()
              else
                _AddCard(onAdd: onAdd),
              const SizedBox(height: HikaSpacing.inline),
              Text(
                switch (method) {
                  CheckoutMethod.delivery => l10n.checkoutPhoneCourier,
                  CheckoutMethod.pickup => l10n.checkoutPhoneBranch,
                },
                style: context.textStyles.caption.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String? get _accountPhoneOrNull => switch (accountPhone) {
    AccountPhoneKnown(:final phone) => phone,
    AccountPhonePending() ||
    AccountPhoneNone() ||
    AccountPhoneUnknown() => null,
  };
}

/// The white card around every variant: the phone icon at the start, the
/// content, and a link at the end. The link's touch target reaches into the
/// card padding, so the card is 56 high with 4 around the link.
class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.child, this.link});

  final Widget child;
  final Widget? link;

  // Design values.
  static const _iconSize = 20.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(
    HikaSpacing.lg,
    HikaSpacing.xs,
    HikaSpacing.xs,
    HikaSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: _padding,
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            HikaIcon(HikaIcons.phone, size: _iconSize, color: c.textSecondary),
            Expanded(child: child),
            ?link,
          ],
        ),
      ),
    );
  }
}

/// The number of the order with «تغيير» (`full`, `pickup`).
class _NumberCard extends StatelessWidget {
  const _NumberCard({required this.phone, required this.onChange});

  final String phone;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _CardFrame(
      link: _Link(
        label: l10n.cartPlaceChange,
        semanticLabel: l10n.checkoutPhoneChangeLabel,
        onTap: onChange,
      ),
      child: Text(
        phoneGroups(phone),
        style: context.textStyles.bodyStrong.copyWith(
          color: context.colors.textPrimary,
        ),
      ),
    );
  }
}

/// The account phone could not be read (P4): «أضف رقم التواصل» with «إضافة».
class _AddCard extends StatelessWidget {
  const _AddCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _CardFrame(
      link: _Link(
        label: l10n.checkoutPhoneAddAction,
        semanticLabel: l10n.checkoutPhoneAdd,
        onTap: onAdd,
      ),
      child: Text(
        l10n.checkoutPhoneAdd,
        style: context.textStyles.bodyStrong.copyWith(
          color: context.colors.textPrimary,
        ),
      ),
    );
  }
}

/// The card while the account phone is read: a gray bar in place of the
/// number, as high as the card with the link.
class _PendingCard extends StatelessWidget {
  const _PendingCard();

  // Design values: the bar is as wide as a number, the box as high as the link.
  static const _barWidth = 120.0;
  static const _barHeight = 13.0;

  @override
  Widget build(BuildContext context) => const _CardFrame(
    child: SizedBox(
      height: HikaSpacing.minTouchTarget,
      child: HikaShimmer(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: _barWidth, height: _barHeight),
        ),
      ),
    ),
  );
}

/// «تغيير» or «إضافة» at the end of the card, read as [semanticLabel].
class _Link extends StatelessWidget {
  const _Link({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HikaPressable(
    onTap: onTap,
    semanticLabel: semanticLabel,
    builder: (context, _) => ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: HikaSpacing.minTouchTarget,
        minHeight: HikaSpacing.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: context.textStyles.labelStrong.copyWith(
              color: context.colors.primaryDeep,
            ),
          ),
        ),
      ),
    ),
  );
}
