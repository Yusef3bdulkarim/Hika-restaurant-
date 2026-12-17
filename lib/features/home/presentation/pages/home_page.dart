import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../domain/entities/home_banner.dart';
import '../../domain/entities/home_content.dart';
import '../bloc/home_bloc.dart';
import '../widgets/category_tiles.dart';
import '../widgets/home_alert.dart';
import '../widgets/home_banners.dart';
import '../widgets/home_header.dart';
import '../widgets/home_rows.dart';

/// The Home tab (design `M3-08`): the red header over the alert, the banners,
/// the categories, the best sellers, the meals and the offers. A block with
/// nothing to show is left out with its title.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) => CustomScrollView(
          slivers: [
            ...homeHeaderSlivers(),
            if (state.content case final content?)
              ..._contentSlivers(context, content, now: state.builtAt!),
          ],
        ),
      ),
    );
  }
}

List<Widget> _contentSlivers(
  BuildContext context,
  HomeContent content, {
  required DateTime now,
}) {
  void openItem(MenuItem item) => _openItem(context, item.id);

  return [
    for (final block in [
      const HomeAlert(),
      if (content.banners.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: HikaSpacing.lg),
          child: HomeBanners(
            banners: content.banners,
            onOpen: (banner) => _openBanner(context, banner.target),
          ),
        ),
      if (content.tiles.isNotEmpty)
        HomeSection(
          title: AppLocalizations.of(context).searchCategoriesTitle,
          child: CategoryTiles(
            tiles: content.tiles,
            onOpen: (tile) => _openTile(context, tile),
          ),
        ),
      if (content.bestSellers.isNotEmpty)
        HomeBestSellers(items: content.bestSellers, now: now, onOpen: openItem),
      if (content.meals.isNotEmpty)
        HomeMeals(
          meals: content.meals,
          onOpen: (meal) => _openMeal(context, meal.id),
        ),
      if (content.offers.isNotEmpty)
        HomeOffers(
          offers: content.offers,
          now: now,
          onOpenItem: openItem,
          onShowAll: () => _openOffers(context),
        ),
      const SizedBox(height: HikaSpacing.xxl),
    ])
      SliverToBoxAdapter(child: block),
  ];
}

void _openBanner(BuildContext context, BannerTarget target) => switch (target) {
  ItemBannerTarget(:final itemId) => _openItem(context, itemId),
  MealBannerTarget(:final mealId) => _openMeal(context, mealId),
  CategoryBannerTarget(:final categoryId) => _openMenuAt(context, categoryId),
  OffersBannerTarget() => _openOffers(context),
};

void _openTile(BuildContext context, HomeTile tile) => switch (tile) {
  MealsTile() => _openMenuAt(context, _menuTop),
  CategoryTile(:final categoryId) => _openMenuAt(context, categoryId),
  // Where the customer left it, like the bottom nav.
  AllMenuTile() => context.goNamed(AppRoutes.menuName),
};

/// The menu goes to its top, where the meals are, for a category it does not
/// have. Firestore keeps ids like `__x__` for itself, so no category has this
/// one.
const _menuTop = '__top__';

void _openMenuAt(BuildContext context, String categoryId) => context.goNamed(
  AppRoutes.menuName,
  queryParameters: {'category': categoryId},
);

void _openItem(BuildContext context, String id) => unawaited(
  context.pushNamed(AppRoutes.itemName, pathParameters: {'id': id}),
);

void _openMeal(BuildContext context, String id) => unawaited(
  context.pushNamed(AppRoutes.mealName, pathParameters: {'id': id}),
);

void _openOffers(BuildContext context) =>
    unawaited(context.pushNamed(AppRoutes.offersName));
