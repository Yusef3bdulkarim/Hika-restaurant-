import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/meal.dart';
import '../bloc/meal_details_bloc.dart';
import '../widgets/item_collapsed_bar.dart';
import '../widgets/item_details_skeleton.dart';
import '../widgets/item_stage_hero.dart';

/// The meal page (design `M4-13`): the cream stage, the sheet over it and
/// the collapsed bar once the stage has scrolled away. Every state keeps a
/// round back button at the top start. No favorite heart (D4).
class MealDetailsPage extends StatelessWidget {
  const MealDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: BlocBuilder<MealDetailsBloc, MealDetailsState>(
          // The sections watch the rest of the state on their own.
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.meal != current.meal,
          builder: (context, state) => switch ((state.status, state.meal)) {
            (
              ViewStatus.success ||
                  ViewStatus.refreshing ||
                  ViewStatus.offlineCached,
              final Meal meal,
            ) =>
              _MealContent(meal: meal),
            (ViewStatus.empty, _) => const _WithBack(child: _MealRemoved()),
            (ViewStatus.offlineEmpty, _) => _WithBack(
              child: OfflineFullScreen(
                message: AppLocalizations.of(context).mealOfflineMessage,
                onRetry: () => _retry(context),
              ),
            ),
            (ViewStatus.error, _) => _WithBack(
              child: ErrorFullScreen(
                title: AppLocalizations.of(context).mealErrorTitle,
                message: AppLocalizations.of(context).mealErrorMessage,
                onRetry: () => _retry(context),
              ),
            ),
            // Initial and loading. The bloc sets a meal with every content
            // status, so content without one never reaches here.
            _ => const _WithBack(child: ItemDetailsSkeleton()),
          },
        ),
      ),
    );
  }

  static void _retry(BuildContext context) =>
      context.read<MealDetailsBloc>().add(const MealDetailsRetried());
}

/// [child] full screen with the round back button over its top start.
class _WithBack extends StatelessWidget {
  const _WithBack({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        const _BackButton(),
      ],
    );
  }
}

/// The round back button under the status bar, at the top start.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: MediaQuery.paddingOf(context).top + HikaSpacing.xs,
      start: HikaSpacing.sm,
      child: HikaIconButton.neutral(
        icon: HikaIcons.back,
        semanticLabel: AppLocalizations.of(context).appBarBack,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// The meal is no longer on the menu: a way back to the whole menu.
class _MealRemoved extends StatelessWidget {
  const _MealRemoved();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      illustration: HikaIllustrations.noSearchResults,
      title: l10n.mealRemovedTitle,
      message: l10n.mealRemovedMessage,
      actionLabel: l10n.mealRemovedAction,
      onAction: () => context.goNamed(AppRoutes.menuName),
    );
  }
}

/// The stage and the sheet in one scroll, with the collapsed bar over them
/// once the stage has gone under it. Only the bar rebuilds on scroll.
class _MealContent extends StatefulWidget {
  const _MealContent({required this.meal});

  final Meal meal;

  @override
  State<_MealContent> createState() => _MealContentState();
}

class _MealContentState extends State<_MealContent> {
  final _scroll = ScrollController();
  final _barShown = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _barShown.dispose();
    super.dispose();
  }

  /// The bar shows once the sheet top has reached the bar bottom.
  void _onScroll() {
    final barBottom =
        MediaQuery.paddingOf(context).top + ItemCollapsedBar.toolbarHeight;
    const sheetTop = ItemStageHero.height - ItemStageHero.sheetOverlap;
    _barShown.value = _scroll.offset >= sheetTop - barBottom;
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomScrollView(
            controller: _scroll,
            slivers: [SliverToBoxAdapter(child: _StageAndSheet(meal: meal))],
          ),
        ),
        const _BackButton(),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ValueListenableBuilder(
            valueListenable: _barShown,
            builder: (context, shown, _) => shown
                ? ItemCollapsedBar(name: meal.name, imageUrl: meal.imageUrl)
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// The stage with the sheet over its bottom edge. The sheet content comes
/// with the next tasks (info block, slots, notes).
class _StageAndSheet extends StatelessWidget {
  const _StageAndSheet({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ItemStageHero(name: meal.name, imageUrl: meal.imageUrl),
        ),
        Padding(
          padding: const EdgeInsets.only(
            top: ItemStageHero.height - ItemStageHero.sheetOverlap,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(HikaRadii.lg),
              ),
              // A hairline over the top edge, from the design.
              boxShadow: [
                BoxShadow(color: c.border, offset: const Offset(0, -1)),
              ],
            ),
            child: const SizedBox(
              width: double.infinity,
              height: HikaSpacing.xxl,
            ),
          ),
        ),
      ],
    );
  }
}
