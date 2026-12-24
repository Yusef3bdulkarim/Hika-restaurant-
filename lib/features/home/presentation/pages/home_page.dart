import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_refresh.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/presentation/open_menu_tile.dart';
import '../../../menu/presentation/widgets/category_tiles.dart';
import '../../../orders/presentation/widgets/waiting_transfer_card.dart';
import '../../domain/entities/home_banner.dart';
import '../../domain/entities/home_content.dart';
import '../bloc/home_bloc.dart';
import '../widgets/home_alert.dart';
import '../widgets/home_banners.dart';
import '../widgets/home_header.dart';
import '../widgets/home_points_card.dart';
import '../widgets/home_rows.dart';
import '../widgets/home_skeleton.dart';

/// The Home tab (design `M3-08`): the red header, always there, over the alert,
/// the card of the order that waits for its transfer, the banners, the points
/// card, the categories, the best sellers, the meals, the new items and the
/// offers. A block with nothing to show is left out with its title.
///
/// The page stays alive behind the other tabs, so a pull and a return to the
/// app work the prices and the offers out again ([HomeRefreshed]).
class HomePage extends StatefulWidget {
  const HomePage({this.onOpenTransfer, super.key});

  /// Opens the transfer page of the order with this id. The card of the
  /// waiting order is there only with it: it reads `WaitingTransferBloc`.
  final ValueChanged<String>? onOpenTransfer;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The longest the pull to refresh circle stays.
  static const _refreshLimit = Duration(seconds: 5);

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // `App` reads the config again itself on a return.
    _lifecycle = AppLifecycleListener(onShow: _refreshContent);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshContent() => context.read<HomeBloc>().add(const HomeRefreshed());

  void _retry() => context.read<HomeBloc>().add(const HomeRetried());

  Future<void> _refresh() {
    _refreshContent();
    final done = Completer<void>();
    context.read<AppConfigBloc>().add(AppConfigRefreshed(done: done));
    return done.future.timeout(_refreshLimit, onTimeout: () {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HikaRefresh(
        onRefresh: _refresh,
        edgeOffset: MediaQuery.paddingOf(context).top,
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            final isLoading = switch (state.status) {
              ViewStatus.initial || ViewStatus.loading => true,
              _ => false,
            };
            return CustomScrollView(
              // The skeleton does not move. The rest can be pulled even when
              // it is short. No iOS bounce: it would pull the greeting away
              // from the pinned strip over it.
              physics: isLoading
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
              slivers: [...homeHeaderSlivers(), ..._bodySlivers(state)],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _bodySlivers(HomeState state) {
    final l10n = AppLocalizations.of(context);
    final onOpenTransfer = widget.onOpenTransfer;
    // The way back to the transfer page is there in every state: under the
    // alert with the content, right under the header over a state view.
    final transferCard = onOpenTransfer == null
        ? null
        : WaitingTransferCard(onOpen: onOpenTransfer);
    final cardSliver = transferCard == null
        ? null
        : SliverToBoxAdapter(child: transferCard);
    return switch (state.status) {
      ViewStatus.initial || ViewStatus.loading => [
        ?cardSliver,
        const SliverToBoxAdapter(child: HomeSkeleton()),
      ],
      ViewStatus.success ||
      ViewStatus.refreshing ||
      ViewStatus.offlineCached => _contentSlivers(
        context,
        state.content!,
        now: state.builtAt!,
        transferCard: transferCard,
      ),
      // No retry button, as on the Menu tab: nothing failed, and new items
      // show by themselves.
      ViewStatus.empty => [
        ?cardSliver,
        _StateSliver(
          EmptyState(
            illustration: HikaIllustrations.noSearchResults,
            title: l10n.menuEmptyTitle,
            message: l10n.menuEmptyMessage,
          ),
        ),
      ],
      ViewStatus.offlineEmpty => [
        ?cardSliver,
        _StateSliver(
          OfflineFullScreen(message: l10n.menuOfflineMessage, onRetry: _retry),
        ),
      ],
      ViewStatus.error => [
        ?cardSliver,
        _StateSliver(
          ErrorFullScreen(
            title: l10n.menuErrorTitle,
            message: l10n.menuErrorMessage,
            onRetry: _retry,
          ),
        ),
      ],
    };
  }
}

/// A state view in the space left under the header; higher than it when big
/// text does not fit, then the page scrolls.
class _StateSliver extends StatelessWidget {
  const _StateSliver(this.view);

  final Widget view;

  @override
  Widget build(BuildContext context) =>
      SliverFillRemaining(hasScrollBody: false, child: view);
}

List<Widget> _contentSlivers(
  BuildContext context,
  HomeContent content, {
  required DateTime now,
  required Widget? transferCard,
}) {
  void openItem(MenuItem item) => _openItem(context, item.id);

  return [
    for (final block in [
      const HomeAlert(),
      ?transferCard,
      if (content.banners.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: HikaSpacing.lg),
          child: HomeBanners(
            banners: content.banners,
            onOpen: (banner) => _openBanner(context, banner.target),
          ),
        ),
      const _PointsCard(),
      if (content.tiles.isNotEmpty)
        HomeSection(
          title: AppLocalizations.of(context).searchCategoriesTitle,
          child: CategoryTiles(
            tiles: content.tiles,
            onOpen: (tile) => openMenuTile(context, tile),
          ),
        ),
      if (content.bestSellers.isNotEmpty)
        HomeBestSellers(items: content.bestSellers, now: now, onOpen: openItem),
      if (content.meals.isNotEmpty)
        HomeMeals(
          meals: content.meals,
          onOpen: (meal) => _openMeal(context, meal.id),
        ),
      if (content.newItems.isNotEmpty)
        HomeNewItems(items: content.newItems, now: now, onOpen: openItem),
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

/// The first time card for an account, the guest card otherwise: a session
/// not known yet, as the header does, and an account with no phone yet, whose
/// button opens the phone step.
class _PointsCard extends StatelessWidget {
  const _PointsCard();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AuthBloc, AuthState, bool>(
      selector: (state) => state is AuthSignedIn,
      builder: (context, signedIn) => signedIn
          ? const HomePointsCard.firstTime()
          : const HomePointsCard.guest(),
    );
  }
}

void _openBanner(BuildContext context, BannerTarget target) => switch (target) {
  ItemBannerTarget(:final itemId) => _openItem(context, itemId),
  MealBannerTarget(:final mealId) => _openMeal(context, mealId),
  CategoryBannerTarget(:final categoryId) => openMenuAt(context, categoryId),
  OffersBannerTarget() => _openOffers(context),
};

void _openItem(BuildContext context, String id) => unawaited(
  context.pushNamed(AppRoutes.itemName, pathParameters: {'id': id}),
);

void _openMeal(BuildContext context, String id) => unawaited(
  context.pushNamed(AppRoutes.mealName, pathParameters: {'id': id}),
);

void _openOffers(BuildContext context) =>
    unawaited(context.pushNamed(AppRoutes.offersName));
