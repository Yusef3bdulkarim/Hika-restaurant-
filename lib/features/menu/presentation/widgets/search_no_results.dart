import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../domain/entities/menu_item.dart';
import 'best_seller_card.dart';
import 'item_add_button.dart';

/// The Search page when [query] matches nothing (design `M3-09-Search`,
/// variant `noresults`): «لم نجد X في القائمة», a hint, the best sellers as
/// cards and «عرض القائمة كاملة». With no best sellers the cards row is left
/// out.
///
/// It only draws and reports taps; the page owns what a tap does. The quick
/// add of a simple item is the card's own ([ItemAddButton]).
class SearchNoResults extends StatelessWidget {
  const SearchNoResults({
    required this.query,
    required this.bestSellers,
    required this.now,
    required this.onBestSellerTap,
    required this.onShowMenu,
    super.key,
  });

  /// The text that found nothing, as shown in the title.
  final String query;
  final List<MenuItem> bestSellers;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  /// A tap on a card, or on the `+` of an item with sizes or flavors.
  final ValueChanged<MenuItem> onBestSellerTap;
  final VoidCallback onShowMenu;

  /// Off the spacing scale, from the design.
  static const _cardsTop = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: HikaSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HikaSpacing.xl,
              HikaSpacing.xxl,
              HikaSpacing.xl,
              0,
            ),
            child: Column(
              children: [
                const HikaIllustration(
                  HikaIllustrations.noSearchResults,
                  size: HikaIllustrationSize.sheet,
                ),
                const SizedBox(height: HikaSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.searchNoResultsTitle(query),
                    textAlign: TextAlign.center,
                    style: t.h2.copyWith(color: c.textPrimary),
                  ),
                ),
                const SizedBox(height: HikaSpacing.inline),
                Text(
                  l10n.searchNoResultsMessage,
                  textAlign: TextAlign.center,
                  style: t.body.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (bestSellers.isNotEmpty) ...[
            const SizedBox(height: _cardsTop),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.md,
                children: [
                  for (final item in bestSellers)
                    BestSellerCard(
                      key: ValueKey(item.id),
                      item: item,
                      now: now,
                      trailing: ItemAddButton(
                        item: item,
                        now: now,
                        onOpen: () => onBestSellerTap(item),
                      ),
                      onTap: () => onBestSellerTap(item),
                    ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HikaSpacing.screenMargin,
              HikaSpacing.xl,
              HikaSpacing.screenMargin,
              0,
            ),
            child: HikaButton.secondary(
              label: l10n.searchShowFullMenu,
              size: HikaButtonSize.large,
              onPressed: onShowMenu,
            ),
          ),
        ],
      ),
    );
  }
}
