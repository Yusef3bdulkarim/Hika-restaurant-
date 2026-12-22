import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_preview.dart';

/// The bill of the cart (design `M5-15-Cart`): [CartBillRows] in a card.
class CartBillCard extends StatelessWidget {
  const CartBillCard({required this.bill, required this.hasArea, super.key});

  final CartBill bill;

  /// See [CartBillRows.hasArea].
  final bool hasArea;

  @override
  Widget build(BuildContext context) => CartBillFrame(
    child: CartBillRows(bill: bill, hasArea: hasArea),
  );
}

/// A row of [CartBillRows] that can be marked.
enum CartBillRow { subtotal, fee, total }

/// The rows of a bill, then the total, without the card. Checkout shows them
/// in its own frame.
///
/// A [LocalBill] knows the items only: subtotal, delivery fee and total.
/// Screen readers hear each row as one node.
class CartBillRows extends StatelessWidget {
  const CartBillRows({
    required this.bill,
    required this.hasArea,
    this.showFee = true,
    this.feeLaterText,
    this.marked = const {},
    super.key,
  });

  final CartBill bill;

  /// Whether a delivery area is chosen. Read for a [LocalBill] only: a
  /// [FullBill] has the area it was priced with.
  final bool hasArea;

  /// False leaves the delivery fee row out, for an order that is picked up.
  final bool showFee;

  /// Stands in for `cartDeliveryFeeLater` when the fee is not known yet
  /// because there is no area.
  final String? feeLaterText;

  /// The rows drawn on yellow: what moved since the customer saw the bill
  /// (checkout, Z14). The cart marks none.
  final Set<CartBillRow> marked;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: switch (bill) {
      FullBill(:final preview) => _full(context, preview),
      LocalBill(:final subtotal) => [
        _subtotalRow(context, subtotal),
        if (showFee)
          _mark(
            CartBillRow.fee,
            hasArea
                ? _feeNoteRow(
                    context,
                    AppLocalizations.of(context).cartDeliveryFeeOffline,
                  )
                : _feeLaterRow(context),
          ),
        const CartBillDivider(),
        _mark(CartBillRow.total, _TotalRow(total: subtotal)),
      ],
    },
  );

  /// [row] on yellow when it is [marked].
  Widget _mark(CartBillRow row, Widget child) =>
      marked.contains(row) ? _MarkedRow(child: child) : child;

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
      if (showFee) _mark(CartBillRow.fee, _feeRow(context, preview)),
      if (preview.balance case BalanceState(:final applied) when applied > 0)
        _BillRow(
          label: l10n.cartBalanceRow,
          value: l10n.moneyOff(applied),
          valueStyle: t.bodyStrong.copyWith(color: c.positiveDeep),
        ),
      const CartBillDivider(),
      _mark(CartBillRow.total, _TotalRow(total: preview.total)),
    ];
  }

  Widget _subtotalRow(BuildContext context, int subtotal) {
    final l10n = AppLocalizations.of(context);
    return _mark(
      CartBillRow.subtotal,
      _BillRow(
        label: l10n.cartSubtotal,
        value: l10n.money(subtotal),
        valueStyle: context.textStyles.bodyStrong.copyWith(
          color: context.colors.textPrimary,
        ),
      ),
    );
  }

  Widget _feeRow(BuildContext context, CartPreview preview) {
    final l10n = AppLocalizations.of(context);
    return switch (preview.delivery) {
      DeliveryPriced(:final fee, isFree: false) => _BillRow(
        label: l10n.cartDeliveryFee,
        value: l10n.money(fee),
        valueStyle: context.textStyles.bodyStrong.copyWith(
          color: context.colors.textPrimary,
        ),
      ),
      DeliveryPriced(:final fee, isFree: true) => _feeFreeRow(
        context,
        oldFee: fee,
      ),
      DeliveryByPhone() => _feeNoteRow(context, l10n.cartDeliveryFeeByPhone),
      DeliveryClosed() || DeliveryAreaMissing() => _feeLaterRow(context),
      null when preview.footerStrip is FreeDeliveryReached => _feeFreeRow(
        context,
      ),
      null => _feeLaterRow(context),
    };
  }

  /// The fee is not known yet: [feeLaterText], or the note of the cart.
  Widget _feeLaterRow(BuildContext context) => _feeNoteRow(
    context,
    feeLaterText ?? AppLocalizations.of(context).cartDeliveryFeeLater,
  );

  /// [oldFee] is null while there is no area to take it from.
  Widget _feeFreeRow(BuildContext context, {int? oldFee}) {
    final l10n = AppLocalizations.of(context);
    return _BillRow(
      label: l10n.cartDeliveryFee,
      value: l10n.cartDeliveryFree,
      valueStyle: context.textStyles.bodySemibold.copyWith(
        color: context.colors.positiveDeep,
      ),
      oldValue: oldFee == null ? null : l10n.money(oldFee),
    );
  }

  /// [note] stands in for a fee that is not known yet.
  Widget _feeNoteRow(BuildContext context, String note) => _BillRow(
    label: AppLocalizations.of(context).cartDeliveryFee,
    value: note,
    valueStyle: context.textStyles.label.copyWith(
      color: context.colors.textSecondary,
    ),
  );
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

/// A marked row: yellow behind it, reaching into the padding of the card on
/// both sides, so its text stays in line with the other rows. A space above
/// and under it keeps the yellow off the rows next to it.
class _MarkedRow extends StatelessWidget {
  const _MarkedRow({required this.child});

  final Widget child;

  // Design values, off the 4 scale.
  static const _bleed = 10.0;
  static const _vertical = 6.0;

  // The user, 07 phone run (2026-12-23): the design draws none.
  static const _space = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: _space),
    child: _yellow(context),
  );

  Widget _yellow(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        top: 0,
        bottom: 0,
        left: -_bleed,
        right: -_bleed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.warningBg,
            borderRadius: BorderRadius.circular(HikaRadii.sm),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: _vertical),
        child: child,
      ),
    ],
  );
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    required this.valueStyle,
    this.oldValue,
  });

  final String label;
  final String value;
  final TextStyle valueStyle;

  /// Struck before [value].
  final String? oldValue;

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
      oldValue: oldValue,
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
    this.oldValue,
  });

  final String label;
  final TextStyle labelStyle;
  final String value;
  final TextStyle valueStyle;

  /// Struck before [value], and read after it.
  final String? oldValue;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: HikaSpacing.md,
      children: [
        Text(label, style: labelStyle),
        Expanded(
          child: switch (oldValue) {
            null => Text(value, textAlign: TextAlign.end, style: valueStyle),
            final oldValue => Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: oldValue,
                    style: context.textStyles.body.copyWith(
                      color: context.colors.textSecondary,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  TextSpan(text: ' $value'),
                ],
              ),
              semanticsLabel: [
                value,
                AppLocalizations.of(context).menuOldPriceLabel(oldValue),
              ].join('\n'),
              textAlign: TextAlign.end,
              style: valueStyle,
            ),
          },
        ),
      ],
    ),
  );
}
