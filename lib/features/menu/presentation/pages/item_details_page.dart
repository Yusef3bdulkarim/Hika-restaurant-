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
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/item_pricing.dart';
import '../bloc/item_details_bloc.dart';
import '../widgets/item_addons_section.dart';
import '../widgets/item_collapsed_bar.dart';
import '../widgets/item_details_skeleton.dart';
import '../widgets/item_flavors_section.dart';
import '../widgets/item_info_block.dart';
import '../widgets/item_size_picker.dart';
import '../widgets/item_stage_hero.dart';

/// The item page (design `M4-12`): the cream stage, the sheet over it and
/// the collapsed bar once the stage has scrolled away. Every state keeps a
/// round back button at the top start. The flavor max notice shows as a
/// snackbar.
class ItemDetailsPage extends StatelessWidget {
  const ItemDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: BlocListener<ItemDetailsBloc, ItemDetailsState>(
          listenWhen: (previous, current) =>
              current.notice != previous.notice &&
              current.notice is ItemFlavorMaxNotice,
          listener: _showFlavorMax,
          child: BlocBuilder<ItemDetailsBloc, ItemDetailsState>(
            builder: (context, state) => switch ((state.status, state.item)) {
              (
                ViewStatus.success ||
                    ViewStatus.refreshing ||
                    ViewStatus.offlineCached,
                final MenuItem item,
              ) =>
                _ItemContent(item: item),
              (ViewStatus.empty, _) => const _WithBack(child: _ItemRemoved()),
              (ViewStatus.offlineEmpty, _) => _WithBack(
                child: OfflineFullScreen(
                  message: AppLocalizations.of(context).itemOfflineMessage,
                  onRetry: () => _retry(context),
                ),
              ),
              (ViewStatus.error, _) => _WithBack(
                child: ErrorFullScreen(
                  title: AppLocalizations.of(context).itemErrorTitle,
                  message: AppLocalizations.of(context).itemErrorMessage,
                  onRetry: () => _retry(context),
                ),
              ),
              // Initial and loading. The bloc sets an item with every content
              // status, so content without one never reaches here.
              _ => const _WithBack(child: ItemDetailsSkeleton()),
            },
          ),
        ),
      ),
    );
  }

  static void _showFlavorMax(BuildContext context, ItemDetailsState state) {
    final count = state.item?.flavors?.count;
    if (count == null) return;
    showHikaSnackbar(
      context,
      AppLocalizations.of(context).itemFlavorsMax(count),
    );
  }

  static void _retry(BuildContext context) =>
      context.read<ItemDetailsBloc>().add(const ItemDetailsRetried());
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

/// The item is no longer on the menu: a way back to the whole menu.
class _ItemRemoved extends StatelessWidget {
  const _ItemRemoved();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      illustration: HikaIllustrations.noSearchResults,
      title: l10n.itemRemovedTitle,
      message: l10n.itemRemovedMessage,
      actionLabel: l10n.itemRemovedAction,
      onAction: () => context.goNamed(AppRoutes.menuName),
    );
  }
}

/// The stage and the sheet in one scroll, with the collapsed bar over them
/// once the stage has gone under it. Only the bar rebuilds on scroll.
class _ItemContent extends StatefulWidget {
  const _ItemContent({required this.item});

  final MenuItem item;

  @override
  State<_ItemContent> createState() => _ItemContentState();
}

class _ItemContentState extends State<_ItemContent> {
  final _scroll = ScrollController();
  final _barShown = ValueNotifier(false);

  /// Reaches the flavors section, to scroll to it and flash its hint.
  final _flavorsKey = GlobalKey<ItemFlavorsSectionState>();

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
    final item = widget.item;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: _StageAndSheet(item: item, flavorsKey: _flavorsKey),
              ),
            ],
          ),
        ),
        const _BackButton(),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ValueListenableBuilder(
            valueListenable: _barShown,
            builder: (context, shown, _) =>
                shown ? ItemCollapsedBar(item: item) : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// The stage with the sheet over its bottom edge.
class _StageAndSheet extends StatelessWidget {
  const _StageAndSheet({required this.item, required this.flavorsKey});

  final MenuItem item;
  final GlobalKey<ItemFlavorsSectionState> flavorsKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      children: [
        Positioned(top: 0, left: 0, right: 0, child: ItemStageHero(item: item)),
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HikaSpacing.lg,
                HikaSpacing.xl,
                HikaSpacing.lg,
                0,
              ),
              child: _SheetBody(item: item, flavorsKey: flavorsKey),
            ),
          ),
        ),
      ],
    );
  }
}

/// The sheet content: the info block, then the sections. Each section
/// follows only its own part of the selection. Required sections come
/// before the optional ones.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.item, required this.flavorsKey});

  final MenuItem item;
  final GlobalKey<ItemFlavorsSectionState> flavorsKey;

  /// The gap above each section, off the spacing scale, from the design.
  static const _sectionGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ItemInfoBlock(item: item, now: now),
        if (item.sizes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child: BlocSelector<ItemDetailsBloc, ItemDetailsState, SizeKey?>(
              selector: (state) => state.selection?.size,
              builder: (context, selected) => ItemSizePicker(
                item: item,
                selected: selected,
                now: now,
                onChosen: (size) =>
                    context.read<ItemDetailsBloc>().add(ItemSizeChosen(size)),
              ),
            ),
          ),
        if (item.flavors case final flavors?)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child:
                BlocSelector<
                  ItemDetailsBloc,
                  ItemDetailsState,
                  ({Map<String, int> counts, int missing})
                >(
                  selector: (state) => switch (state.selection) {
                    final selection? => (
                      counts: selection.flavorCounts,
                      missing: missingFlavors(item, selection),
                    ),
                    null => (counts: const {}, missing: flavors.count),
                  },
                  builder: (context, flavorState) => ItemFlavorsSection(
                    key: flavorsKey,
                    group: flavors,
                    counts: flavorState.counts,
                    missing: flavorState.missing,
                    onAdded: (id) => context.read<ItemDetailsBloc>().add(
                      ItemFlavorAdded(id),
                    ),
                    onRemoved: (id) => context.read<ItemDetailsBloc>().add(
                      ItemFlavorRemoved(id),
                    ),
                  ),
                ),
          ),
        if (item.addons.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child: BlocSelector<ItemDetailsBloc, ItemDetailsState, Set<String>>(
              selector: (state) => state.selection?.addonIds ?? const {},
              builder: (context, selected) => ItemAddonsSection(
                addons: item.addons,
                selected: selected,
                onToggled: (id) =>
                    context.read<ItemDetailsBloc>().add(ItemAddonToggled(id)),
              ),
            ),
          ),
      ],
    );
  }
}
