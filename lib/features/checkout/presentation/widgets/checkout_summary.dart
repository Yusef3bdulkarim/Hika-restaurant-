import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/inline_error_block.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_bill.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/utils/line_details.dart';
import '../../../cart/presentation/line_choices_text.dart';
import '../../../cart/presentation/widgets/cart_bill_card.dart';
import '../../../cart/presentation/widgets/cart_bill_skeleton.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/order_change.dart';
import '../bloc/checkout_bloc.dart';
import '../bloc/order_send_bloc.dart';
import 'checkout_change_alerts.dart';
import 'order_send_alert.dart';

/// What is paid for, under its title (design `M5-16-Checkout`: full, pickup,
/// outrange, callout; P1, Q23, Q26, Q28).
///
/// One card: the row «3 أصناف» that opens the billed lines in place, the rows
/// of the bill ([CartBillRows]) and the points line; «تعديل السلة» under it.
/// No bill yet → the bars of the cart. The server could not price → the box
/// «تعذر تحديث الأسعار» over the card. Every item out → the alert alone.
/// After a `changed` answer, its alerts over the card and the rows they moved
/// on yellow (Z12-Z15). While an order has no sure answer, its alert under
/// the title, over them ([OrderSendAlert], P3). The widget decides nothing:
/// it draws what it is given.
class CheckoutSummary extends StatelessWidget {
  const CheckoutSummary({
    required this.lines,
    required this.bill,
    required this.pricing,
    required this.method,
    required this.hasPlace,
    required this.menu,
    required this.isAllOut,
    required this.onRetry,
    required this.onEditCart,
    this.changes = const [],
    this.cart = Cart.empty,
    this.areaName,
    this.send = const OrderSendIdle(),
    super.key,
  });

  /// The lines the bill bills, at the billed price (`billedLines` of the
  /// bloc): a sold out line is not here, so it is not listed or counted.
  final List<CartLine> lines;

  /// The bill of [method], null while there is none to show.
  final CartBill? bill;
  final CheckoutLoad pricing;

  /// Delivery or pickup: whether the bill has a fee row.
  final CheckoutMethod method;

  /// An address or an area is chosen: the fee row of a bill with no fee says
  /// «تحدد بعد إضافة العنوان» when not.
  final bool hasPlace;

  /// The live menu for the choices of a line, null until it is loaded.
  final Menu? menu;

  /// Every item of the order is sold out (Q28).
  final bool isAllOut;

  /// Asks for the prices again, from the box of a failed pricing.
  final VoidCallback onRetry;

  /// Opens the cart, from «تعديل السلة».
  final VoidCallback onEditCart;

  /// What the last `changed` answer moved, in page order: none by default.
  final List<OrderChange> changes;

  /// See [CheckoutChangeAlerts.cart].
  final Cart cart;

  /// See [CheckoutChangeAlerts.areaName].
  final String? areaName;

  /// The order of the page, as `OrderSendBloc` tells it: see
  /// [OrderSendAlert].
  final OrderSendState send;

  // Design values.
  static const _editTop = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.checkoutSummary),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: isAllOut
              ? InlineAlert(
                  tone: InlineAlertTone.warning,
                  title: l10n.checkoutAllOut,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OrderSendAlert(state: send),
                    CheckoutChangeAlerts(
                      changes: changes,
                      cart: cart,
                      menu: menu,
                      areaName: areaName,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: HikaSpacing.sm,
                      children: [
                        if (pricing == CheckoutLoad.failed)
                          InlineErrorBlock(
                            message: l10n.cartPriceErrorTitle,
                            onRetry: onRetry,
                          ),
                        ?_card(context),
                      ],
                    ),
                  ],
                ),
        ),
        if (!isAllOut)
          Padding(
            // With the padding of the link, its text starts at the margin.
            padding: const EdgeInsetsDirectional.only(
              start: HikaSpacing.screenMargin - HikaSpacing.md,
              top: _editTop,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: HikaLinkButton(
                label: l10n.checkoutEditCart,
                onPressed: onEditCart,
              ),
            ),
          ),
      ],
    );
  }

  /// The card, or the bars while there is no bill. Null when the pricing
  /// failed with nothing to show: the box says it all.
  Widget? _card(BuildContext context) {
    final bill = this.bill;
    if (bill == null) {
      return pricing == CheckoutLoad.failed ? null : const CartBillSkeleton();
    }
    final l10n = AppLocalizations.of(context);
    final points = switch (bill) {
      FullBill(:final preview) => preview.points,
      LocalBill() => null,
    };

    return CartBillFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ItemsRow(lines: lines, menu: menu),
          CartBillRows(
            bill: bill,
            hasArea: hasPlace,
            showFee: method == CheckoutMethod.delivery,
            feeLaterText: hasPlace ? null : l10n.checkoutFeeLater,
            marked: markedBillRowsOf(changes),
          ),
          if (points != null)
            Padding(
              padding: const EdgeInsets.only(top: HikaSpacing.md),
              child: Semantics(
                container: true,
                child: Text(
                  switch (method) {
                    CheckoutMethod.delivery => l10n.cartPoints(
                      points.points,
                      formatNumber(points.points),
                      l10n.money(points.value),
                    ),
                    CheckoutMethod.pickup => l10n.checkoutPointsPickup(
                      points.points,
                      formatNumber(points.points),
                      l10n.money(points.value),
                    ),
                  },
                  style: context.textStyles.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// «3 أصناف» with a chevron, over a line (P1): a tap opens the billed lines
/// under it, in place, and another closes them. The chevron turns and the
/// lines grow over [HikaMotion.base]; with reduced motion both change at once
/// (an [AnimatedSize] cannot take a zero duration, so it is left out). Screen
/// readers hear the row as a button that is open or closed. Whether it is
/// open is local to the row: the page never needs it.
class _ItemsRow extends StatefulWidget {
  const _ItemsRow({required this.lines, required this.menu});

  final List<CartLine> lines;
  final Menu? menu;

  @override
  State<_ItemsRow> createState() => _ItemsRowState();
}

class _ItemsRowState extends State<_ItemsRow> {
  bool _open = false;

  // Design values.
  static const _chevron = 20.0;
  static const _gapUnder = 6.0;
  static const _halfTurn = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final lines = _open
        ? Padding(
            padding: const EdgeInsets.only(bottom: _gapUnder),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in widget.lines)
                  _LineRow(line: line, menu: widget.menu),
              ],
            ),
          )
        : const SizedBox(width: double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HikaPressable(
          onTap: () => setState(() => _open = !_open),
          // Merged into the pressable's node, so the button reads open or
          // closed.
          builder: (context, _) => Semantics(
            expanded: _open,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: HikaSpacing.minTouchTarget,
              ),
              padding: const EdgeInsets.only(bottom: _gapUnder),
              child: Row(
                spacing: HikaSpacing.sm,
                children: [
                  Expanded(
                    child: Text(
                      l10n.checkoutItems(widget.lines.length),
                      style: context.textStyles.bodySemibold.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? _halfTurn : 0,
                    duration: reduceMotion ? Duration.zero : HikaMotion.base,
                    child: HikaIcon(
                      HikaIcons.chevronDown,
                      size: _chevron,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: reduceMotion
              ? lines
              : ClipRect(
                  child: AnimatedSize(
                    duration: HikaMotion.base,
                    curve: Curves.easeInOut,
                    alignment: Alignment.topCenter,
                    child: lines,
                  ),
                ),
        ),
        const SizedBox(height: _gapUnder),
      ],
    );
  }
}

/// One billed line (P1): the quantity in a small box, the name, the choices
/// under it in gray, and the price of all its pieces at the end. No choices
/// line while the menu is not here. Screen readers hear the line as one node.
class _LineRow extends StatelessWidget {
  const _LineRow({required this.line, required this.menu});

  final CartLine line;
  final Menu? menu;

  // Design values, off the 4 scale.
  static const _qtyBox = 28.0;
  static const _verticalPadding = 6.0;
  static const _lineGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final menu = this.menu;
    final choices = menu == null
        ? null
        : lineChoicesText(l10n, lineDetails(line, menu));

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.sm,
          children: [
            Container(
              constraints: const BoxConstraints(
                minWidth: _qtyBox,
                minHeight: _qtyBox,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(HikaRadii.sm),
              ),
              child: Text(
                formatNumber(line.qty),
                style: t.captionStrong.copyWith(color: c.textPrimary),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _lineGap,
                children: [
                  Text(line.name, style: t.body.copyWith(color: c.textPrimary)),
                  if (choices != null)
                    Text(
                      choices,
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                ],
              ),
            ),
            Text(
              l10n.money(line.unitPrice * line.qty),
              style: t.bodyStrong.copyWith(color: c.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
