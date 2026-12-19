import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_preview.dart';

/// The bill of the cart (design `M5-15-Cart`): its rows, then the total.
///
/// A [LocalBill] knows the items only: subtotal, delivery fee and total.
/// Screen readers hear each row as one node.
class CartBillCard extends StatelessWidget {
  const CartBillCard({required this.bill, super.key});

  final CartBill bill;

  @override
  Widget build(BuildContext context) => CartBillFrame(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (bill) {
        FullBill(:final preview) => _full(context, preview),
        LocalBill(:final subtotal) => [
          _subtotalRow(context, subtotal),
          _feeLaterRow(context),
          const CartBillDivider(),
          _TotalRow(total: subtotal),
        ],
      },
    ),
  );

  List<Widget> _full(BuildContext context, CartPreview preview) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;

    return [
      _subtotalRow(context, preview.subtotal),
      // A percent of a very small subtotal rounds down to 0.
      if (preview.code case CodeApplied(:final discount) when discount > 0)
        _BillRow(
          label: l10n.cartCodeDiscount,
          value: l10n.moneyOff(discount),
          valueStyle: t.bodyStrong.copyWith(color: c.positiveDeep),
        ),
      if (preview.footerStrip is FreeDeliveryReached)
        _BillRow(
          label: l10n.cartDeliveryFee,
          value: l10n.cartDeliveryFree,
          valueStyle: t.bodySemibold.copyWith(color: c.positiveDeep),
        )
      else if (preview.deliveryFee case final fee?)
        _BillRow(
          label: l10n.cartDeliveryFee,
          value: l10n.money(fee),
          valueStyle: t.bodyStrong.copyWith(color: c.textPrimary),
        )
      else
        _feeLaterRow(context),
      if (preview.balance case BalanceState(:final applied) when applied > 0)
        _BillRow(
          label: l10n.cartBalanceRow,
          value: l10n.moneyOff(applied),
          valueStyle: t.bodyStrong.copyWith(color: c.positiveDeep),
        ),
      const CartBillDivider(),
      _TotalRow(total: preview.total),
    ];
  }

  Widget _subtotalRow(BuildContext context, int subtotal) {
    final l10n = AppLocalizations.of(context);
    return _BillRow(
      label: l10n.cartSubtotal,
      value: l10n.money(subtotal),
      valueStyle: context.textStyles.bodyStrong.copyWith(
        color: context.colors.textPrimary,
      ),
    );
  }

  Widget _feeLaterRow(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _BillRow(
      label: l10n.cartDeliveryFee,
      value: l10n.cartDeliveryFeeLater,
      valueStyle: context.textStyles.label.copyWith(
        color: context.colors.textSecondary,
      ),
    );
  }
}

/// The card around the bill, shared with its skeleton.
class CartBillFrame extends StatelessWidget {
  const CartBillFrame({required this.child, super.key});

  final Widget child;

  /// The least height of a row over the divider.
  static const rowHeight = 30.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(HikaSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: child,
    );
  }
}

/// The line over the total.
class CartBillDivider extends StatelessWidget {
  const CartBillDivider({super.key});

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: _gap),
    child: SizedBox(height: 1, child: ColoredBox(color: context.colors.border)),
  );
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    required this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle valueStyle;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: CartBillFrame.rowHeight),
    child: _LabelValue(
      label: label,
      labelStyle: context.textStyles.body.copyWith(
        color: context.colors.textSecondary,
      ),
      value: value,
      valueStyle: valueStyle,
    ),
  );
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    return _LabelValue(
      label: l10n.cartTotal,
      labelStyle: t.title.copyWith(color: c.textPrimary),
      value: l10n.money(total),
      valueStyle: t.priceLarge.copyWith(color: c.textPrimary),
    );
  }
}

/// [label] at the start and [value] at the end, on one baseline. A long value
/// wraps, the label does not.
class _LabelValue extends StatelessWidget {
  const _LabelValue({
    required this.label,
    required this.labelStyle,
    required this.value,
    required this.valueStyle,
  });

  final String label;
  final TextStyle labelStyle;
  final String value;
  final TextStyle valueStyle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: HikaSpacing.md,
      children: [
        Text(label, style: labelStyle),
        Expanded(
          child: Text(value, textAlign: TextAlign.end, style: valueStyle),
        ),
      ],
    ),
  );
}
