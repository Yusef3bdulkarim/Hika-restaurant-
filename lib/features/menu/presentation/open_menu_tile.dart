import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../domain/entities/menu_tile.dart';

void openMenuTile(BuildContext context, MenuTile tile) => switch (tile) {
  MealsTile() => openMenuAt(context, _menuTop),
  CategoryTile(:final categoryId) => openMenuAt(context, categoryId),
  // Where the customer left it, like the bottom nav.
  AllMenuTile() => context.goNamed(AppRoutes.menuName),
};

/// The menu goes to its top, where the meals are, for a category it does not
/// have. Firestore keeps ids like `__x__` for itself, so no category has this
/// one.
const _menuTop = '__top__';

void openMenuAt(BuildContext context, String categoryId) => context.goNamed(
  AppRoutes.menuName,
  queryParameters: {'category': categoryId},
);
