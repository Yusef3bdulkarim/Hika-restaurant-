import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/category_circle.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';

/// The Search page before typing (design `M3-09-Search`, variants `recent`
/// and `first`): the recent searches, the best sellers and the categories.
/// A block with nothing in it is left out.
///
/// It only draws and reports taps; the page owns what a tap does.
class SearchIdleView extends StatelessWidget {
  const SearchIdleView({
    required this.recent,
    required this.bestSellers,
    required this.categories,
    required this.onRecentTap,
    required this.onRecentRemoved,
    required this.onRecentCleared,
    required this.onBestSellerTap,
    required this.onCategoryTap,
    super.key,
  });

  /// The recent searches, newest first.
  final List<String> recent;
  final List<MenuItem> bestSellers;
  final List<MenuCategory> categories;

  final ValueChanged<String> onRecentTap;
  final ValueChanged<String> onRecentRemoved;
  final VoidCallback onRecentCleared;
  final ValueChanged<MenuItem> onBestSellerTap;
  final ValueChanged<MenuCategory> onCategoryTap;

  /// Space over the best sellers and the categories blocks.
  static const _blockGap = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: HikaSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (recent.isNotEmpty) ...[
            const SizedBox(height: HikaSpacing.md),
            Padding(
              // The link has its own 12 on each side, so its text ends on
              // the screen margin.
              padding: const EdgeInsetsDirectional.only(
                start: HikaSpacing.screenMargin,
                end: HikaSpacing.screenMargin - HikaSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(child: _BlockTitle(l10n.searchRecentTitle)),
                  HikaLinkButton(
                    label: l10n.searchRecentClearAll,
                    onPressed: onRecentCleared,
                  ),
                ],
              ),
            ),
            _Chips(
              children: [
                for (final entry in recent)
                  _RecentChip(
                    key: ValueKey(entry),
                    entry: entry,
                    onTap: () => onRecentTap(entry),
                    onRemoved: () => onRecentRemoved(entry),
                  ),
              ],
            ),
          ],
          if (bestSellers.isNotEmpty) ...[
            const SizedBox(height: _blockGap),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: _BlockTitle(l10n.menuSectionBestSellers),
            ),
            _Chips(
              children: [
                for (final item in bestSellers)
                  _BestSellerChip(
                    key: ValueKey(item.id),
                    name: item.name,
                    onTap: () => onBestSellerTap(item),
                  ),
              ],
            ),
          ],
          if (categories.isNotEmpty) ...[
            const SizedBox(height: _blockGap),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: _BlockTitle(l10n.searchCategoriesTitle),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(
                left: HikaSpacing.screenMargin,
                right: HikaSpacing.screenMargin,
                top: HikaSpacing.xs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: HikaSpacing.md,
                children: [
                  for (final category in categories)
                    CategoryCircle(
                      key: ValueKey(category.id),
                      name: category.name,
                      imageUrl: category.imageUrl,
                      onTap: () => onCategoryTap(category),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A block title, read as a heading. At least 44 high (design).
class _BlockTitle extends StatelessWidget {
  const _BlockTitle(this.text);

  final String text;

  static const _minHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: context.textStyles.title.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The chips of a block: they wrap, 8 apart, 4 under the title.
class _Chips extends StatelessWidget {
  const _Chips({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: HikaSpacing.screenMargin,
        right: HikaSpacing.screenMargin,
        top: HikaSpacing.xs,
      ),
      child: Wrap(
        spacing: HikaSpacing.sm,
        runSpacing: HikaSpacing.sm,
        children: children,
      ),
    );
  }
}

/// One recent search: the text searches again, the × removes it. Two
/// buttons in one pill, each 48 high.
class _RecentChip extends StatelessWidget {
  const _RecentChip({
    required this.entry,
    required this.onTap,
    required this.onRemoved,
    super.key,
  });

  final String entry;
  final VoidCallback onTap;
  final VoidCallback onRemoved;

  static const _paddingStart = 14.0;
  static const _removeWidth = 40.0;
  static const _removeIconSize = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.full),
        border: Border.all(color: c.borderStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: HikaPressable(
              onTap: onTap,
              builder: (context, _) => ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: HikaSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: _paddingStart,
                  ),
                  child: Align(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      entry,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.label.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          HikaPressable(
            onTap: onRemoved,
            semanticLabel: AppLocalizations.of(context)
                .searchRecentRemove(entry),
            builder: (context, _) => SizedBox(
              width: _removeWidth,
              height: HikaSpacing.minTouchTarget,
              child: Center(
                child: HikaIcon(
                  HikaIcons.close,
                  size: _removeIconSize,
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One best seller: the trend icon and the item name, opens the item page.
class _BestSellerChip extends StatelessWidget {
  const _BestSellerChip({required this.name, required this.onTap, super.key});

  final String name;
  final VoidCallback onTap;

  static const _paddingX = 14.0;
  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: _paddingX),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(HikaRadii.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: HikaSpacing.inline,
          children: [
            HikaIcon(HikaIcons.trend, size: _iconSize, color: c.textSecondary),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.label.copyWith(color: c.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
