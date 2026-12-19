import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/presentation/widgets/best_sellers_row.dart';

/// The cart with no lines (design `M5-15-Cart`, variant `empty`): a compact
/// top that sends to the Menu, the best sellers, then a link to the offers.
/// It scrolls, so it needs a bounded height.
///
/// It only draws and reports taps; the page owns what a tap does. The quick
/// add of a simple item is the card's own.
class CartEmptyView extends StatelessWidget {
  const CartEmptyView({
    required this.bestSellers,
    required this.hasOffers,
    required this.now,
    required this.onBrowseMenu,
    required this.onOpenItem,
    required this.onOpenOffers,
    super.key,
  });

  /// With none, the row and its title are left out.
  final List<MenuItem> bestSellers;

  /// An offer runs now: the link to the offers shows.
  final bool hasOffers;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;
  final VoidCallback onBrowseMenu;

  /// A tap on a card, or on the `+` of an item with something to choose.
  final ValueChanged<MenuItem> onOpenItem;
  final VoidCallback onOpenOffers;

  // Design values, off the type and spacing scales.
  static const _titleSize = 22.0;
  static const _titleLineHeight = 1.35;
  static const _sectionTop = 18.0;
  static const _linkTop = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: HikaSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: HikaSpacing.screenMargin,
            ),
            child: Column(
              children: [
                const HikaIllustration(
                  HikaIllustrations.emptyPizzaBox,
                  size: HikaIllustrationSize.inline,
                ),
                const SizedBox(height: HikaSpacing.sm),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.cartEmptyTitle,
                    textAlign: TextAlign.center,
                    style: t.h2.copyWith(
                      color: c.textPrimary,
                      fontSize: _titleSize,
                      height: _titleLineHeight,
                    ),
                  ),
                ),
                Text(
                  l10n.cartEmptyMessage,
                  textAlign: TextAlign.center,
                  style: t.bodySmall.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: HikaSpacing.md),
                // Hugs its label (the primary button fills the width otherwise).
                IntrinsicWidth(
                  child: HikaButton.primary(
                    label: l10n.cartEmptyAction,
                    onPressed: onBrowseMenu,
                  ),
                ),
              ],
            ),
          ),
          if (bestSellers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HikaSpacing.screenMargin,
                _sectionTop,
                HikaSpacing.screenMargin,
                HikaSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.menuSectionBestSellers,
                  style: t.title.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            BestSellersRow(items: bestSellers, now: now, onOpen: onOpenItem),
          ],
          if (hasOffers) ...[
            // The row keeps `sm` under its cards already.
            SizedBox(
              height: bestSellers.isEmpty
                  ? _linkTop
                  : _linkTop - HikaSpacing.sm,
            ),
            Center(
              child: HikaLinkButton(
                label: l10n.cartEmptyOffers,
                onPressed: onOpenOffers,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
