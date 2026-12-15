import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/quick_add_button.dart';
import '../../domain/entities/offers.dart';
import 'offer_end_label.dart';
import 'offer_pill_button.dart';
import 'offer_ticket.dart';

/// A discounted item (design `M4-14`, assumption 12). An item with sizes or
/// flavors to pick has «اطلبه», which opens its page; a simple one has
/// «إضافة», then the stepper. A sold out item is faded, with «نفد اليوم» in
/// place of the button and no end date.
///
/// [onOpen] takes taps on the whole ticket but the button, sold out too.
class ItemTicket extends StatelessWidget {
  const ItemTicket({
    required this.offer,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final ItemOffer offer;

  /// The time [offer] was built at: decides the prices.
  final DateTime now;

  /// Opens the item page.
  final VoidCallback onOpen;

  static const _soldOutOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = offer.item;
    // An item offer always has a discount.
    final percent = item.discount!.percent;
    final ticket = OfferTicket(
      value: '$percent%',
      unit: l10n.offerStubDiscount,
      body: _Body(offer: offer, now: now),
      footer: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: item.isSoldOut
            ? const _SoldOut()
            : _OrderButton(item: item, now: now, onOpen: onOpen),
      ),
    );
    return Semantics(
      container: true,
      button: true,
      // Says the discount: screen readers skip the stub.
      label: '${item.name}\n${l10n.menuBadgeDiscount(percent)}',
      onTap: onOpen,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        onTap: onOpen,
        child: item.isSoldOut
            ? Opacity(opacity: _soldOutOpacity, child: ticket)
            : ticket,
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.offer, required this.now});

  final ItemOffer offer;
  final DateTime now;

  static const _thumb = 64.0;
  static const _thumbInset = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final item = offer.item;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.md,
      children: [
        // The ticket label says the name.
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: _thumb,
            child: HikaNetworkImage(
              url: item.imageUrl,
              name: item.name,
              inset: _thumbInset,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              ExcludeSemantics(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.title.copyWith(color: c.textPrimary),
                ),
              ),
              _Price(item: item, now: now),
              if (!item.isSoldOut) OfferEndLabel(offer: offer),
            ],
          ),
        ),
      ],
    );
  }
}

/// The price after the discount, then the old one struck.
class _Price extends StatelessWidget {
  const _Price({required this.item, required this.now});

  final MenuItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final (:price, :oldPrice, :startsFrom) = item.priceAt(now);
    final money = l10n.money(price);
    return Wrap(
      spacing: HikaSpacing.inline,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(
          startsFrom ? l10n.menuStartsFrom(money) : money,
          style: t.bodySemibold.copyWith(
            fontWeight: FontWeight.w700,
            color: item.isSoldOut ? c.textSecondary : c.positiveDeep,
          ),
        ),
        if (oldPrice != null)
          Text(
            l10n.money(oldPrice),
            semanticsLabel: l10n.menuOldPriceLabel(l10n.money(oldPrice)),
            style: t.caption.copyWith(
              color: c.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

class _OrderButton extends StatelessWidget {
  const _OrderButton({
    required this.item,
    required this.now,
    required this.onOpen,
  });

  final MenuItem item;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (item.opensDetails) {
      return OfferPillButton(
        label: l10n.offerOrder,
        semanticLabel: item.sizes.length > 1
            ? l10n.menuChooseSize(item.name)
            : l10n.menuChooseFlavors(item.name),
        onTap: onOpen,
      );
    }
    return QuickAddButton(
      item: item,
      now: now,
      addBuilder: (onAdd) => OfferPillButton(
        label: l10n.offerAdd,
        semanticLabel: l10n.menuAddItem(item.name),
        onTap: onAdd,
      ),
    );
  }
}

class _SoldOut extends StatelessWidget {
  const _SoldOut();

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context).menuSoldOutToday,
      style: context.textStyles.labelStrong.copyWith(
        fontWeight: FontWeight.w700,
        color: context.colors.textSecondary,
      ),
    );
  }
}
