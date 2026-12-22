import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../../cart/domain/utils/line_details.dart';
import '../../../cart/presentation/widgets/cart_bill_card.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/presentation/widgets/meal_pick_labels.dart';
import '../../domain/entities/order_change.dart';

/// The alerts over the bill after a `changed` answer of the order (design
/// `M5-16-Checkout`: cprice, cout, cfee, ccode, cbalance; Z12, Z13): one for
/// each change of the items, the fee, the code and the balance, stacked in
/// the order of [changes], which is the order of the page. Each one is read
/// by screen readers when it appears.
///
/// The address, the time and the payment tell their own changes, and a fee
/// told by phone now has the note under the address (Z15): no alert here.
/// Nothing to tell → nothing.
class CheckoutChangeAlerts extends StatelessWidget {
  const CheckoutChangeAlerts({
    required this.changes,
    required this.cart,
    required this.menu,
    required this.areaName,
    super.key,
  });

  /// In page order (`CheckoutState.changes`).
  final List<OrderChange> changes;

  /// The cart the changes are about: the names of its lines, the ones left
  /// out included, and its code.
  final Cart cart;

  /// The live menu, null until it is loaded.
  final Menu? menu;

  /// The name of the delivery area, null while it is not known: the fee
  /// alert is left out then, its row is still marked.
  final String? areaName;

  // Design value: the gap under an alert, to the next one or to the card.
  static const _gap = HikaSpacing.md;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = [for (final change in changes) ?_textOf(l10n, change)];
    if (texts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final text in texts)
          Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: InlineAlert(tone: InlineAlertTone.warning, title: text),
          ),
      ],
    );
  }

  /// Null when [change] has no alert over the bill, or when what it names is
  /// not known: a line that is not in [cart] any more, an area with no name.
  String? _textOf(AppLocalizations l10n, OrderChange change) =>
      switch (change) {
        PriceChanged(:final key, :final oldPrice, :final newPrice) =>
          switch (_lineOf(key)) {
            final line? => l10n.cartPriceChanged(
              _nameOf(l10n, line),
              l10n.money(newPrice),
              l10n.money(oldPrice),
            ),
            null => null,
          },
        LineOut(:final key) => switch (_lineOf(key)) {
          final ItemLine line => l10n.changeItemOut(_nameOf(l10n, line)),
          final MealLine line => l10n.changeMealOut(line.name),
          null => null,
        },
        MealPartOut(:final key, :final itemId) => switch (_lineOf(key)) {
          final line? => switch (menu?.itemById(itemId)) {
            final item? => l10n.changeMealPartOut(item.name, line.name),
            null => l10n.changeMealPartOutUnknown(line.name),
          },
          null => null,
        },
        LineGone(:final key) => switch (_lineOf(key)) {
          final ItemLine line => l10n.changeItemGone(_nameOf(l10n, line)),
          final MealLine line => l10n.changeMealGone(line.name),
          null => null,
        },
        FeeChanged(:final newFee) => switch (areaName) {
          final area? when newFee == 0 => l10n.changeFeeFree(area),
          final area? => l10n.changeFee(area, l10n.money(newFee)),
          null => null,
        },
        CodeLost(state: CodeBelowMin(:final code, :final minOrder)) =>
          l10n.cartCodeBelowMin(code, l10n.money(minOrder)),
        CodeLost(:final state) => switch (state?.code ?? cart.promoCode) {
          final code? => l10n.changeCodeLost(code),
          null => null,
        },
        DiscountChanged(:final discount) => l10n.changeDiscount(
          l10n.money(discount),
        ),
        BalanceChanged(state: null) ||
        BalanceChanged(
          state: BalanceState(available: 0),
        ) => l10n.changeBalanceNone,
        BalanceChanged(
          state: BalanceState(canUse: false, :final available, :final minUse),
        ) =>
          l10n.changeBalanceLow(l10n.money(available), l10n.money(minUse)),
        BalanceChanged(state: BalanceState(:final available)) =>
          l10n.changeBalance(l10n.money(available)),
        AreaClosedNow() ||
        AreaGone() ||
        FeeByPhoneNow() ||
        TimeLost() ||
        TransferLost() => null,
      };

  CartLine? _lineOf(String key) =>
      cart.lines.where((line) => line.key == key).firstOrNull;

  /// «بيتزا سجق متوسط»: the size only when the item has more than one.
  String _nameOf(AppLocalizations l10n, CartLine line) =>
      switch (lineDetails(line, menu).size) {
        final size? => l10n.mealPickWithSize(line.name, sizeName(l10n, size)),
        null => line.name,
      };
}

/// The rows of the bill that [changes] moved, drawn on yellow (Z14): a price
/// or an item → «المجموع» · the fee, also when it is told by phone now (Z15)
/// → its row · the code, the balance → «الإجمالي».
Set<CartBillRow> markedBillRowsOf(List<OrderChange> changes) => {
  for (final change in changes)
    ?switch (change) {
      PriceChanged() ||
      LineOut() ||
      MealPartOut() ||
      LineGone() => CartBillRow.subtotal,
      FeeChanged() || FeeByPhoneNow() => CartBillRow.fee,
      CodeLost() || DiscountChanged() || BalanceChanged() => CartBillRow.total,
      AreaClosedNow() || AreaGone() || TimeLost() || TransferLost() => null,
    },
};
