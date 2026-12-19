import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/qty_stepper.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/utils/line_details.dart';
import '../../domain/utils/line_offer.dart';
import '../line_choices_text.dart';

/// One line of «أصنافك» (design `M5-15-Cart`): 64 photo, name, choices, the
/// price of all its pieces and the stepper.
///
/// Only an offer strikes a price (V3): the one to pay in `positiveDeep`, the one
/// before the offer next to it. A meal never does: the server counts no saving
/// for it. A changed price shows the live one with «كان» under it, on offer too.
/// A line that is not billed shows its price in `textDisabled`. [alert] says
/// why, under the line and inside its border.
/// With [onDetails], «عرض التفاصيل» is under the choices, and a tap on the photo,
/// the name or the choices does the same (J1).
/// Screen readers hear the line as one label; «عرض التفاصيل», the stepper and
/// [alert] stay their own nodes.
class CartLineRow extends StatelessWidget {
  const CartLineRow({
    required this.line,
    required this.menu,
    required this.status,
    required this.now,
    required this.onQtyChanged,
    required this.onRemove,
    required this.onMaxTap,
    this.onDetails,
    this.alert,
    super.key,
  });

  final CartLine line;

  /// The live menu, null until it is loaded.
  final Menu? menu;

  /// Null until the server priced the line.
  final LineStatus? status;

  /// Decides whether an offer still runs.
  final DateTime now;

  /// Called with the new quantity, 1 to [maxLineQty].
  final ValueChanged<int> onQtyChanged;

  /// Called by the trash, at 1.
  final VoidCallback onRemove;

  /// Called by plus at [maxLineQty].
  final VoidCallback onMaxTap;

  /// Opens the details of the line, null when it has nothing to edit.
  final VoidCallback? onDetails;
  final Widget? alert;

  static const _photoSize = 64.0;
  static const _chevronSize = 16.0;
  static const _verticalPadding = 14.0;
  static const _alertGap = 10.0;
  static const _lineGap = 2.0;

  /// How far the touch area of the stepper reaches past its pill.
  static const _stepperOverhang = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alert = this.alert;
    final details = lineDetails(line, menu);
    final choices = lineChoicesText(l10n, details);

    String money(int unitPrice) => l10n.money(unitPrice * line.qty);
    final (price, struckPrice, priceWas) = switch (status) {
      LinePriceChanged(:final unitPrice, :final oldUnitPrice) => (
        money(unitPrice),
        null,
        l10n.cartPriceWas(money(oldUnitPrice)),
      ),
      null || LineOk() => (
        money(line.unitPrice),
        switch (priceBeforeOffer(line, menu, now)) {
          final full? => money(full),
          null => null,
        },
        null,
      ),
      LineSoldOut() ||
      LineMealPartOut() ||
      LineRemoved() => (money(line.unitPrice), null, null),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HikaSpacing.lg,
          _verticalPadding,
          HikaSpacing.lg,
          alert == null
              ? _verticalPadding - _stepperOverhang
              : _verticalPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _alertGap - _stepperOverhang,
          children: [
            Semantics(
              container: true,
              // Keeps the stepper out of the label, as its own node.
              explicitChildNodes: true,
              label: [
                line.name,
                ?choices,
                price,
                if (struckPrice != null) l10n.menuOldPriceLabel(struckPrice),
                ?priceWas,
              ].join('\n'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.md,
                children: [
                  SizedBox.square(
                    dimension: _photoSize,
                    child: ExcludeSemantics(child: _photo(details.imageUrl)),
                  ),
                  Expanded(
                    child: _details(
                      context,
                      choices: choices,
                      price: price,
                      struckPrice: struckPrice,
                      priceWas: priceWas,
                    ),
                  ),
                ],
              ),
            ),
            ?alert,
          ],
        ),
      ),
    );
  }

  Widget _photo(String? url) {
    final photo = HikaNetworkImage(url: url, name: line.name);
    final onDetails = this.onDetails;
    if (onDetails == null) return photo;
    return HikaPressable(onTap: onDetails, builder: (_, _) => photo);
  }

  Widget _details(
    BuildContext context, {
    required String? choices,
    required String price,
    required String? struckPrice,
    required String? priceWas,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _lineGap,
      children: [
        _nameAndChoices(context, choices),
        Padding(
          padding: const EdgeInsets.only(
            top: HikaSpacing.inline - _stepperOverhang,
          ),
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: _price(
                    context,
                    price: price,
                    struckPrice: struckPrice,
                    priceWas: priceWas,
                  ),
                ),
              ),
              _stepper(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _price(
    BuildContext context, {
    required String price,
    required String? struckPrice,
    required String? priceWas,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    final isBilled = status?.isBilled ?? true;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: HikaSpacing.inline,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              price,
              style: t.bodySemibold.copyWith(
                color: !isBilled
                    ? c.textDisabled
                    : struckPrice == null
                    ? c.textPrimary
                    : c.positiveDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (struckPrice != null)
              Text(
                struckPrice,
                style: t.caption.copyWith(
                  color: c.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),
        if (priceWas != null)
          Text(priceWas, style: t.micro.copyWith(color: c.textSecondary)),
      ],
    );
  }

  /// With «عرض التفاصيل» under them, they are one tap target and one button for
  /// screen readers: with the name alone it is already over 48 high.
  Widget _nameAndChoices(BuildContext context, String? choices) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final onDetails = this.onDetails;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _lineGap,
      children: [
        Text(line.name, style: t.bodySemibold.copyWith(color: c.textPrimary)),
        if (choices != null)
          Text(choices, style: t.caption.copyWith(color: c.textSecondary)),
        if (onDetails != null)
          Padding(
            padding: const EdgeInsets.only(
              top: HikaSpacing.xs,
              bottom: _lineGap,
            ),
            child: Row(
              spacing: HikaSpacing.xs,
              children: [
                Flexible(
                  child: Text(
                    l10n.cartLineDetails,
                    style: t.labelStrong.copyWith(color: c.primaryDeep),
                  ),
                ),
                HikaIcon(
                  HikaIcons.chevronDown,
                  size: _chevronSize,
                  color: c.primaryDeep,
                ),
              ],
            ),
          ),
      ],
    );
    if (onDetails == null) return ExcludeSemantics(child: content);
    return HikaPressable(
      onTap: onDetails,
      semanticLabel: l10n.cartLineDetailsLabel(line.name),
      builder: (_, _) => content,
    );
  }

  Widget _stepper(BuildContext context) {
    final qty = line.qty;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).menuQtyInCart(line.name),
      child: QtyStepper.compact(
        quantity: qty,
        onIncrement: qty < maxLineQty ? () => onQtyChanged(qty + 1) : null,
        onDecrement: () => onQtyChanged(qty - 1),
        onRemove: onRemove,
        onMaxTap: onMaxTap,
      ),
    );
  }
}
