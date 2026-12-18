import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/card_row.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../menu/domain/entities/meal.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/item_add_button.dart';
import '../../../menu/presentation/widgets/meal_card.dart';
import '../../../offers/domain/entities/offers.dart';
import '../../../offers/presentation/widgets/code_ticket.dart';
import '../../../offers/presentation/widgets/item_ticket.dart';
import 'home_item_card.dart';

/// One titled block of Home (design `M3-08`): the title, an optional [action]
/// at the end of its line, and the [child] under it. It brings its own space
/// above, so a block left out leaves no gap.
class HomeSection extends StatelessWidget {
  const HomeSection({
    required this.title,
    required this.child,
    this.action,
    super.key,
  });

  final String title;
  final Widget? action;
  final Widget child;

  static const _topSpace = HikaSpacing.lg + HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: _topSpace),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: HikaSpacing.minTouchTarget,
            ),
            child: Row(
              spacing: HikaSpacing.sm,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: context.textStyles.h2.copyWith(
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                ),
                ?action,
              ],
            ),
          ),
        ),
        const SizedBox(height: HikaSpacing.xs),
        child,
      ],
    );
  }
}

/// «الأكثر طلبا».
class HomeBestSellers extends StatelessWidget {
  const HomeBestSellers({
    required this.items,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<MenuItem> items;

  /// Decides the prices and the badges.
  final DateTime now;

  /// Opens the item page.
  final ValueChanged<MenuItem> onOpen;

  @override
  Widget build(BuildContext context) => _ItemRow(
    title: AppLocalizations.of(context).menuSectionBestSellers,
    rowBadge: const BestSellerBadge(),
    items: items,
    now: now,
    onOpen: onOpen,
  );
}

/// «جديد»: the new items, with no «جديد» badge on their cards.
class HomeNewItems extends StatelessWidget {
  const HomeNewItems({
    required this.items,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<MenuItem> items;

  /// Decides the prices and the badges.
  final DateTime now;

  /// Opens the item page.
  final ValueChanged<MenuItem> onOpen;

  @override
  Widget build(BuildContext context) => _ItemRow(
    title: AppLocalizations.of(context).homeNewItemsTitle,
    rowBadge: const NewBadge(),
    items: items,
    now: now,
    onOpen: onOpen,
  );
}

/// A titled row of item cards, each with its `+`.
class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.title,
    required this.rowBadge,
    required this.items,
    required this.now,
    required this.onOpen,
  });

  final String title;
  final ItemBadge rowBadge;
  final List<MenuItem> items;
  final DateTime now;
  final ValueChanged<MenuItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return HomeSection(
      title: title,
      child: CardRow(
        children: [
          for (final item in items)
            HomeItemCard(
              key: ValueKey(item.id),
              item: item,
              now: now,
              rowBadge: rowBadge,
              trailing: ItemAddButton(
                item: item,
                now: now,
                onOpen: () => onOpen(item),
              ),
              onTap: () => onOpen(item),
            ),
        ],
      ),
    );
  }
}

/// «الوجبات», with the meal cards of the Menu.
class HomeMeals extends StatelessWidget {
  const HomeMeals({required this.meals, required this.onOpen, super.key});

  final List<Meal> meals;

  /// Opens the meal page.
  final ValueChanged<Meal> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HomeSection(
      title: l10n.menuSectionMeals,
      child: CardRow(
        children: [
          for (final meal in meals)
            MealCard(
              key: ValueKey(meal.id),
              meal: meal,
              // A meal has parts to pick, so its `+` opens the page too.
              trailing: HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: l10n.menuChooseMealParts(meal.name),
                onPressed: () => onOpen(meal),
              ),
              onTap: () => onOpen(meal),
            ),
        ],
      ),
    );
  }
}

/// «العروض»: the tickets of the Offers page side by side, with «عرض الكل».
class HomeOffers extends StatelessWidget {
  const HomeOffers({
    required this.offers,
    required this.now,
    required this.onOpenItem,
    required this.onShowAll,
    super.key,
  });

  final List<Offer> offers;

  /// The time [offers] was built at.
  final DateTime now;

  /// Opens the item page.
  final ValueChanged<MenuItem> onOpenItem;

  /// Opens the Offers page.
  final VoidCallback onShowAll;

  static const _ticketWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HomeSection(
      title: l10n.offersTitle,
      action: HikaLinkButton(
        label: l10n.homeOffersShowAll,
        onPressed: onShowAll,
        padding: HikaSpacing.xs,
      ),
      child: CardRow(
        equalHeight: true,
        children: [for (final offer in offers) _ticket(offer)],
      ),
    );
  }

  Widget _ticket(Offer offer) => switch (offer) {
    CodeOffer() => SizedBox(
      key: ValueKey(('code', offer.code.code)),
      width: _ticketWidth,
      child: CodeTicket(offer: offer),
    ),
    ItemOffer() => SizedBox(
      key: ValueKey(('item', offer.item.id)),
      width: _ticketWidth,
      child: ItemTicket(
        offer: offer,
        now: now,
        onOpen: () => onOpenItem(offer.item),
      ),
    ),
  };
}
