import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/entities/menu_tile.dart';
import '../../../menu/presentation/widgets/best_sellers_row.dart';
import '../../../menu/presentation/widgets/category_tiles.dart';
import '../../../offers/domain/entities/offers.dart';
import '../../../offers/presentation/widgets/code_ticket.dart';
import '../../../offers/presentation/widgets/item_ticket.dart';
import 'cart_section_title.dart';

/// The cart with no lines (design `M5-15-Cart`, variant `empty`): a card that
/// sends to the Menu, the best sellers, one offer, then the category tiles. A
/// section with nothing to show is left out with its title.
/// It scrolls, so it needs a bounded height.
///
/// It only draws and reports taps; the page owns what a tap does. The quick
/// add of a simple item and «استخدام» of a code are their widgets' own.
class CartEmptyView extends StatelessWidget {
  const CartEmptyView({
    required this.bestSellers,
    required this.offer,
    required this.tiles,
    required this.now,
    required this.onBrowseMenu,
    required this.onOpenItem,
    required this.onOpenOffers,
    required this.onOpenTile,
    super.key,
  });

  final List<MenuItem> bestSellers;
  final Offer? offer;
  final List<MenuTile> tiles;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;
  final VoidCallback onBrowseMenu;

  /// A tap on a card or on the ticket of an item, or on their button when the
  /// item has something to choose.
  final ValueChanged<MenuItem> onOpenItem;
  final VoidCallback onOpenOffers;
  final ValueChanged<MenuTile> onOpenTile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offer = this.offer;
    final hasSections =
        bestSellers.isNotEmpty || offer != null || tiles.isNotEmpty;
    // The row keeps `sm` under its cards already.
    final underBestSellers = bestSellers.isEmpty
        ? CartSectionTitle.gap
        : CartSectionTitle.gap - HikaSpacing.sm;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        top: HikaSpacing.sm,
        bottom: HikaSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StartCard(
            message: hasSections
                ? l10n.cartEmptySuggest
                : l10n.cartEmptyMessage,
            onBrowseMenu: onBrowseMenu,
          ),
          if (bestSellers.isNotEmpty) ...[
            CartSectionTitle(l10n.menuSectionBestSellers),
            BestSellersRow(items: bestSellers, now: now, onOpen: onOpenItem),
          ],
          if (offer != null) ...[
            CartSectionTitle(
              l10n.cartEmptyOffersTitle,
              topPadding: underBestSellers,
              link: (label: l10n.cartEmptyOffersAll, onTap: onOpenOffers),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: switch (offer) {
                CodeOffer() => CodeTicket(offer: offer),
                ItemOffer(:final item) => ItemTicket(
                  offer: offer,
                  now: now,
                  onOpen: () => onOpenItem(item),
                ),
              },
            ),
          ],
          if (tiles.isNotEmpty) ...[
            CartSectionTitle(
              l10n.searchCategoriesTitle,
              topPadding: offer == null
                  ? underBestSellers
                  : CartSectionTitle.gap,
            ),
            Padding(
              padding: const EdgeInsets.only(top: HikaSpacing.xs),
              child: CategoryTiles(tiles: tiles, onOpen: onOpenTile),
            ),
          ],
        ],
      ),
    );
  }
}

/// «السلة فارغة» with a line of help and the button to the Menu.
class _StartCard extends StatelessWidget {
  const _StartCard({required this.message, required this.onBrowseMenu});

  final String message;
  final VoidCallback onBrowseMenu;

  // Design values, off the type and spacing scales.
  static const _titleSize = 18.0;
  static const _titleLineHeight = 1.5;
  static const _buttonTop = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      padding: const EdgeInsets.all(HikaSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.cartEmptyTitle,
              style: t.h3.copyWith(
                color: c.textPrimary,
                fontSize: _titleSize,
                fontWeight: FontWeight.w700,
                height: _titleLineHeight,
              ),
            ),
          ),
          Text(message, style: t.bodySmall.copyWith(color: c.textSecondary)),
          const SizedBox(height: _buttonTop),
          HikaButton.primary(
            label: l10n.cartEmptyAction,
            size: HikaButtonSize.large,
            onPressed: onBrowseMenu,
          ),
        ],
      ),
    );
  }
}
