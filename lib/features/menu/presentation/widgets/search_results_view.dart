import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/search_results.dart';
import 'highlighted_text.dart';
import 'item_add_button.dart';
import 'meal_search_row.dart';
import 'menu_item_row.dart';

/// What a search found (design `M3-09-Search`, variants `typing` and
/// `category`), in the order of [SearchResults] (V6): the «كل أصناف X» rows,
/// the available items, the «الوجبات» group, then the sold-out items and
/// meals. A group with nothing in it is left out.
///
/// It only draws and reports taps; the page owns what a tap does. The quick
/// add of a simple item is the row's own ([ItemAddButton]).
class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    required this.results,
    required this.now,
    required this.onCategoryTap,
    required this.onItemTap,
    required this.onMealTap,
    super.key,
  });

  final SearchResults results;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  final ValueChanged<MenuCategory> onCategoryTap;

  /// A tap on an item row, or on the `+` of an item with sizes or flavors.
  final ValueChanged<MenuItem> onItemTap;

  /// A tap on a meal row or on its `+`.
  final ValueChanged<Meal> onMealTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The line over the first row of a group; each row draws its bottom line.
    final line = Divider(height: 1, thickness: 1, color: context.colors.border);
    final hasAvailable = results.items.isNotEmpty || results.meals.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.only(
        top: HikaSpacing.md,
        bottom: HikaSpacing.lg,
      ),
      children: [
        for (final hit in results.categories)
          Padding(
            key: ValueKey(('category', hit.category.id)),
            padding: const EdgeInsetsDirectional.fromSTEB(
              HikaSpacing.screenMargin,
              0,
              HikaSpacing.screenMargin,
              HikaSpacing.md,
            ),
            child: _CategoryRow(
              hit: hit,
              onTap: () => onCategoryTap(hit.category),
            ),
          ),
        if (results.items.isNotEmpty) ...[
          line,
          for (final hit in results.items) _itemRow(hit),
        ],
        if (results.meals.isNotEmpty) ...[
          _GroupTitle(l10n.menuSectionMeals),
          line,
          for (final hit in results.meals) _mealRow(hit),
        ],
        if (results.soldOut.isNotEmpty) ...[
          if (hasAvailable) const SizedBox(height: HikaSpacing.lg),
          line,
          for (final hit in results.soldOut)
            switch (hit) {
              ItemHit() => _itemRow(hit),
              MealHit() => _mealRow(hit),
            },
        ],
      ],
    );
  }

  Widget _itemRow(ItemHit hit) {
    final item = hit.item;
    void open() => onItemTap(item);
    return MenuItemRow(
      key: ValueKey(('item', item.id)),
      item: item,
      now: now,
      nameMatches: hit.nameRanges,
      trailing: ItemAddButton(item: item, now: now, onOpen: open),
      onTap: open,
    );
  }

  Widget _mealRow(MealHit hit) => MealSearchRow(
    key: ValueKey(('meal', hit.meal.id)),
    hit: hit,
    onTap: () => onMealTap(hit.meal),
  );
}

/// «كل أصناف X»: opens the whole category whose name matches. The match
/// shows in the brand red, like in an item name.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.hit, required this.onTap});

  final CategoryHit hit;
  final VoidCallback onTap;

  /// Off the spacing scale, from the design.
  static const _minHeight = 64.0;
  static const _photoSize = 48.0;
  static const _photoInset = 3.0;
  static const _chevronSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final category = hit.category;
    final title = l10n.searchCategoryAll(category.name);
    final count = l10n.menuItemsCount(category.items.length);
    // The ARB text ends with the name, so the name's ranges move by what
    // comes before it.
    final shift = title.length - category.name.length;

    return HikaPressable(
      onTap: onTap,
      semanticLabel: '$title\n$count',
      builder: (context, _) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsetsDirectional.fromSTEB(
          HikaSpacing.sm,
          HikaSpacing.sm,
          HikaSpacing.md,
          HikaSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: c.primaryTint,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            SizedBox.square(
              dimension: _photoSize,
              // The row owns the tap, so the failed photo's retry stays off.
              child: IgnorePointer(
                child: HikaNetworkImage(
                  url: category.imageUrl,
                  name: category.name,
                  shape: const HikaImageCircle(),
                  inset: _photoInset,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  HighlightedText(
                    title,
                    matches: [
                      for (final range in hit.nameRanges)
                        (start: range.start + shift, end: range.end + shift),
                    ],
                    style: t.bodySemibold.copyWith(color: c.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    count,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            HikaIcon(
              HikaIcons.seeAll,
              size: _chevronSize,
              color: c.primaryDeep,
            ),
          ],
        ),
      ),
    );
  }
}

/// The small title over a group of rows («الوجبات»), read as a heading.
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        HikaSpacing.lg,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: context.textStyles.captionSemibold.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
