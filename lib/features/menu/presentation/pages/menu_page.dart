import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/utils/menu_sections.dart';
import '../bloc/menu_bloc.dart';
import '../widgets/best_seller_card.dart';
import '../widgets/meal_card.dart';
import '../widgets/menu_item_row.dart';
import '../widgets/menu_section_header.dart';
import '../widgets/menu_skeleton.dart';

/// The Menu tab (design `M4-11`): the «القائمة» header over the live menu,
/// one block per [MenuSection] in the order the [MenuBloc] gives.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _MenuHeader(),
            Expanded(
              child: BlocBuilder<MenuBloc, MenuState>(
                builder: (context, state) => switch (state.status) {
                  ViewStatus.initial ||
                  ViewStatus.loading => const MenuSkeleton(),
                  ViewStatus.success ||
                  ViewStatus.refreshing ||
                  ViewStatus.offlineCached => _MenuContent(
                    sections: state.sections,
                    now: DateTime.now(),
                  ),
                  ViewStatus.empty => const _MenuEmpty(),
                  ViewStatus.offlineEmpty => OfflineFullScreen(
                    message: AppLocalizations.of(context).menuOfflineMessage,
                    onRetry: () => _retry(context),
                  ),
                  ViewStatus.error => ErrorFullScreen(
                    title: AppLocalizations.of(context).menuErrorTitle,
                    message: AppLocalizations.of(context).menuErrorMessage,
                    onRetry: () => _retry(context),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _retry(BuildContext context) =>
      context.read<MenuBloc>().add(const MenuRetried());
}

class _MenuEmpty extends StatelessWidget {
  const _MenuEmpty();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: EmptyState(
        illustration: HikaIllustrations.noSearchResults,
        title: l10n.menuEmptyTitle,
        message: l10n.menuEmptyMessage,
      ),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: HikaAppBar.height,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context).navMenu,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.h1.copyWith(color: c.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuContent extends StatelessWidget {
  const _MenuContent({required this.sections, required this.now});

  final List<MenuSection> sections;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        for (final section in sections)
          switch (section) {
            MealsSection() => _MealsSection(section),
            BestSellersSection() => _BestSellersSection(section, now: now),
            CategorySection() => _CategorySection(section, now: now),
          },
      ],
    );
  }
}

class _MealsSection extends StatelessWidget {
  const _MealsSection(this.section);

  final MealsSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final meals = section.meals;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: MenuSectionHeader(
            title: l10n.menuSectionMeals,
            count: l10n.menuMealsCount(meals.length),
          ),
        ),
        SliverToBoxAdapter(
          child: _CardRow(
            children: [
              for (final meal in meals)
                MealCard(key: ValueKey(meal.id), meal: meal),
            ],
          ),
        ),
      ],
    );
  }
}

class _BestSellersSection extends StatelessWidget {
  const _BestSellersSection(this.section, {required this.now});

  final BestSellersSection section;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: MenuSectionHeader(
            title: AppLocalizations.of(context).menuSectionBestSellers,
          ),
        ),
        SliverToBoxAdapter(
          child: _CardRow(
            children: [
              for (final item in section.items)
                BestSellerCard(key: ValueKey(item.id), item: item, now: now),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection(this.section, {required this.now});

  final CategorySection section;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = section.items;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: MenuSectionHeader(
            title: section.category.name,
            count: l10n.menuItemsCount(items.length),
            note: section.allSoldOut ? l10n.menuCategorySoldOut : null,
          ),
        ),
        // The line over the first row; each row draws its own bottom line.
        SliverToBoxAdapter(
          child: Divider(height: 1, thickness: 1, color: context.colors.border),
        ),
        SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, i) =>
              MenuItemRow(key: ValueKey(items[i].id), item: items[i], now: now),
        ),
      ],
    );
  }
}

/// A side-scrolling row of cards under a section header.
class _CardRow extends StatelessWidget {
  const _CardRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(width: HikaSpacing.md),
            child,
          ],
        ],
      ),
    );
  }
}
