import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_search_field.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';
import '../bloc/search_bloc.dart';
import '../widgets/menu_skeleton.dart';
import '../widgets/search_idle_view.dart';
import '../widgets/search_no_results.dart';
import '../widgets/search_results_view.dart';

/// The Search page (design `M3-09`): back and the search field, always on
/// top, over what the menu and the typed text give. The keyboard opens on
/// entry.
///
/// The menu comes first: its first load shows row skeletons, and a menu
/// that could not load shows the Menu tab's offline or error screen with a
/// retry. With a menu: the before-typing view ([SearchIdleView]) until the
/// text is long enough to search, then the results ([SearchResultsView]) or
/// [SearchNoResults].
///
/// The page owns the field's text; the [SearchBloc] gets every change.
/// Opening a result saves the text as a recent search.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(SearchEvent event) => context.read<SearchBloc>().add(event);

  void _onQueryChanged(String query) => _add(SearchQueryChanged(query));

  /// A recent search goes back into the field and is searched again.
  void _onRecentTap(String entry) {
    _controller.value = TextEditingValue(
      text: entry,
      selection: TextSelection.collapsed(offset: entry.length),
    );
    _onQueryChanged(entry);
  }

  void _openItem(MenuItem item) => unawaited(
    context.pushNamed(AppRoutes.itemName, pathParameters: {'id': item.id}),
  );

  void _openMeal(Meal meal) => unawaited(
    context.pushNamed(AppRoutes.mealName, pathParameters: {'id': meal.id}),
  );

  /// Leaves Search for the Menu tab, scrolled to [category].
  void _openCategory(MenuCategory category) => context.goNamed(
    AppRoutes.menuName,
    queryParameters: {'category': category.id},
  );

  void _onResultItemTap(MenuItem item) {
    _add(const SearchResultOpened());
    _openItem(item);
  }

  void _onResultMealTap(Meal meal) {
    _add(const SearchResultOpened());
    _openMeal(meal);
  }

  void _onResultCategoryTap(MenuCategory category) {
    _add(const SearchResultOpened());
    _openCategory(category);
  }

  Widget _body(BuildContext context, SearchState state) {
    final l10n = AppLocalizations.of(context);
    return switch (state.status) {
      ViewStatus.initial || ViewStatus.loading => const _SearchSkeleton(),
      ViewStatus.offlineEmpty => OfflineFullScreen(
        message: l10n.menuOfflineMessage,
        onRetry: () => _add(const SearchRetried()),
      ),
      ViewStatus.error => ErrorFullScreen(
        title: l10n.menuErrorTitle,
        message: l10n.menuErrorMessage,
        onRetry: () => _add(const SearchRetried()),
      ),
      ViewStatus.success ||
      ViewStatus.refreshing ||
      ViewStatus.offlineCached ||
      ViewStatus.empty => _menuBody(state),
    };
  }

  /// Under the field once the menu is known (an empty menu too: it has
  /// nothing to find and no best sellers).
  Widget _menuBody(SearchState state) {
    if (!state.hasQuery) {
      return SearchIdleView(
        recent: state.recent,
        bestSellers: state.bestSellerChips,
        categories: state.categories,
        onRecentTap: _onRecentTap,
        onRecentRemoved: (entry) => _add(RecentSearchRemoved(entry)),
        onRecentCleared: () => _add(const RecentSearchesCleared()),
        onBestSellerTap: _openItem,
        onCategoryTap: _openCategory,
      );
    }
    final now = DateTime.now();
    if (state.results.isEmpty) {
      return SearchNoResults(
        query: state.query.trim(),
        bestSellers: state.bestSellers,
        now: now,
        onBestSellerTap: _openItem,
        onShowMenu: () => context.go(AppRoutes.menu),
      );
    }
    return SearchResultsView(
      results: state.results,
      now: now,
      onCategoryTap: _onResultCategoryTap,
      onItemTap: _onResultItemTap,
      onMealTap: _onResultMealTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    // No app bar here, and the Home pill leaves light icons behind it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SearchHeader(
                controller: _controller,
                onChanged: _onQueryChanged,
                onSubmitted: () => _add(const SearchSubmitted()),
              ),
              Expanded(
                child: BlocBuilder<SearchBloc, SearchState>(builder: _body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back and the search field, 64 high (design `M3-09-Search`).
class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: HikaSpacing.xs,
        end: HikaSpacing.screenMargin,
        top: HikaSpacing.sm,
        bottom: HikaSpacing.sm,
      ),
      child: Row(
        spacing: HikaSpacing.xs,
        children: [
          HikaIconButton.bare(
            icon: HikaIcons.back,
            semanticLabel: l10n.appBarBack,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: HikaSearchField(
              semanticLabel: l10n.searchInMenu,
              placeholder: l10n.searchInMenu,
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
        ],
      ),
    );
  }
}

/// The first menu load: the shape of the first results, shining together.
/// It does not scroll.
class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton();

  static const _rowCount = 3;

  @override
  Widget build(BuildContext context) {
    return HikaShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: HikaSpacing.md),
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.colors.border)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _rowCount; i++) const MenuRowSkeleton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
