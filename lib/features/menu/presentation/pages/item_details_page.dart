import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/presentation/add_to_cart.dart';
import '../../domain/entities/item_selection.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/item_pricing.dart';
import '../../domain/utils/menu_item_display.dart';
import '../bloc/item_details_bloc.dart';
import '../widgets/item_addons_section.dart';
import '../widgets/item_bottom_bar.dart';
import '../widgets/item_collapsed_bar.dart';
import '../widgets/item_details_skeleton.dart';
import '../widgets/item_favorite_button.dart';
import '../widgets/item_flavors_section.dart';
import '../widgets/item_info_block.dart';
import '../widgets/item_notes_row.dart';
import '../widgets/item_size_picker.dart';
import '../widgets/item_size_swap_notice.dart';
import '../widgets/item_sold_out_block.dart';
import '../widgets/item_stage_hero.dart';

/// The item page (design `M4-12`): the cream stage, the sheet over it and
/// the collapsed bar once the stage has scrolled away. Every state keeps a
/// round back button at the top start, and an item on screen the favorite
/// heart at the top end. The flavor max and favorite failed notices show as
/// snackbars. A sold out item shows the sold out block and similar items in
/// place of the choices, with no bottom bar.
///
/// With [editing] the button saves the choices over that cart line (design
/// `M4-12-Edit`).
class ItemDetailsPage extends StatelessWidget {
  const ItemDetailsPage({this.editing, super.key});

  /// The cart line being edited, null to add a new one.
  final ItemLine? editing;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: BlocListener<ItemDetailsBloc, ItemDetailsState>(
          listenWhen: (previous, current) =>
              current.notice != previous.notice && current.notice != null,
          listener: _showNotice,
          child: _AccountSync(
            child: BlocBuilder<ItemDetailsBloc, ItemDetailsState>(
              // The sections watch the rest of the state on their own.
              buildWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.item != current.item,
              builder: (context, state) => switch ((state.status, state.item)) {
                (
                  ViewStatus.success ||
                      ViewStatus.refreshing ||
                      ViewStatus.offlineCached,
                  final MenuItem item,
                ) =>
                  _ItemContent(item: item, editing: editing),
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
      ),
    );
  }

  static void _showNotice(BuildContext context, ItemDetailsState state) {
    final l10n = AppLocalizations.of(context);
    switch (state.notice) {
      case ItemFlavorMaxNotice():
        final count = state.item?.flavors?.count;
        if (count == null) return;
        showHikaSnackbar(context, l10n.itemFlavorsMax(count));
      case ItemFavoriteFailedNotice():
        showHikaSnackbar(
          context,
          l10n.itemFavoriteFailed,
          tone: HikaSnackbarTone.error,
        );
      case null:
        return;
    }
  }

  static void _retry(BuildContext context) =>
      context.read<ItemDetailsBloc>().add(const ItemDetailsRetried());
}

/// Tells the bloc which account owns the favorites: the one in the
/// [AuthBloc] now, then every change of it. An unknown session sends
/// nothing until it is known.
class _AccountSync extends StatefulWidget {
  const _AccountSync({required this.child});

  final Widget child;

  @override
  State<_AccountSync> createState() => _AccountSyncState();
}

class _AccountSyncState extends State<_AccountSync> {
  @override
  void initState() {
    super.initState();
    _send(context.read<AuthBloc>().state);
  }

  /// Signed in → its uid · guest or phone step not done → no uid · unknown
  /// → null, nothing to send yet.
  static ({String? uid})? _accountOf(AuthState state) => switch (state) {
    AuthSignedIn(:final user) => (uid: user.uid),
    AuthGuest() || AuthNeedsPhone() => (uid: null),
    AuthUnknown() => null,
  };

  void _send(AuthState state) {
    if (_accountOf(state) case (:final uid)) {
      context.read<ItemDetailsBloc>().add(ItemAccountChanged(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          _accountOf(current) != _accountOf(previous),
      listener: (context, state) => _send(state),
      child: widget.child,
    );
  }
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

/// The favorite heart, on the stage under the status bar at the top end or
/// in the collapsed bar. A tap asks for an account first (guest or phone
/// step not done), then toggles the favorite.
class _FavoriteHeart extends StatelessWidget {
  const _FavoriteHeart({required this.onStage});

  final bool onStage;

  Future<void> _toggle(BuildContext context) async {
    if (!await requireAccount(context, AuthReason.favorites)) return;
    if (!context.mounted) return;
    context.read<ItemDetailsBloc>().add(const ItemFavoriteToggled());
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ItemDetailsBloc, ItemDetailsState, bool>(
      selector: (state) => state.isFavorite,
      builder: (context, isFavorite) => onStage
          ? ItemFavoriteButton.stage(
              isFavorite: isFavorite,
              onPressed: () => unawaited(_toggle(context)),
            )
          : ItemFavoriteButton.bar(
              isFavorite: isFavorite,
              onPressed: () => unawaited(_toggle(context)),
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
  const _ItemContent({required this.item, required this.editing});

  final MenuItem item;
  final ItemLine? editing;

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

  /// Scrolls the flavors section up to just under the collapsed bar, then
  /// flashes its hint.
  Future<void> _revealFlavors() async {
    final section = _flavorsKey.currentContext?.findRenderObject();
    if (section == null) return;
    final barBottom =
        MediaQuery.paddingOf(context).top + ItemCollapsedBar.toolbarHeight;
    final position = _scroll.position;
    final target =
        (RenderAbstractViewport.of(section)
                    .getOffsetToReveal(section, 0)
                    .offset -
                barBottom -
                HikaSpacing.lg)
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(
        target,
        duration: HikaMotion.moment,
        curve: Curves.easeInOutCubic,
      );
    }
    _flavorsKey.currentState?.flash();
  }

  /// Adds the line, or saves it over the edited one, behind the account gate,
  /// then closes the page (I2, E10).
  ///
  /// The line is built from the live item and selection once the gate is
  /// passed, so a price change while it was open is added at the new price
  /// and a sold out item adds nothing.
  Future<void> _add() async {
    final item = widget.item;
    final selection = context.read<ItemDetailsBloc>().state.selection;
    if (selection == null || !canAdd(item, selection)) return;
    final added = await addToCart(context, () {
      final live = context.read<ItemDetailsBloc>().state;
      return switch ((live.item, live.selection)) {
        (final item?, final selection?) when canAdd(item, selection) => toLine(
          item,
          selection,
          DateTime.now(),
        ),
        _ => null,
      };
    }, replacing: widget.editing?.key);
    if (added && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    SliverToBoxAdapter(
                      child: _StageAndSheet(
                        item: item,
                        flavorsKey: _flavorsKey,
                      ),
                    ),
                  ],
                ),
              ),
              const _BackButton(),
              PositionedDirectional(
                top: MediaQuery.paddingOf(context).top + HikaSpacing.xs,
                end: HikaSpacing.sm,
                child: const _FavoriteHeart(onStage: true),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ValueListenableBuilder(
                  valueListenable: _barShown,
                  builder: (context, shown, _) => shown
                      ? ItemCollapsedBar(
                          name: item.name,
                          imageUrl: item.imageUrl,
                          trailing: const _FavoriteHeart(onStage: false),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        if (!item.isSoldOut)
          BlocSelector<
            ItemDetailsBloc,
            ItemDetailsState,
            ({int qty, int total, int missing, bool ready})?
          >(
            selector: (state) => switch (state.selection) {
              final selection? => (
                qty: selection.qty,
                total: totalPrice(item, selection, DateTime.now()),
                missing: missingFlavors(item, selection),
                ready: canAdd(item, selection),
              ),
              // No selection yet: nothing to add.
              null => null,
            },
            builder: (context, bar) => switch (bar) {
              final bar? => ItemBottomBar(
                qty: bar.qty,
                total: bar.total,
                missing: bar.missing,
                onQtyChanged: (qty) =>
                    context.read<ItemDetailsBloc>().add(ItemQtyChanged(qty)),
                onAdd: bar.ready ? _add : null,
                onMissingTap: _revealFlavors,
                isEdit: widget.editing != null,
              ),
              null => const SizedBox.shrink(),
            },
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
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ItemStageHero(name: item.name, imageUrl: item.imageUrl),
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
/// before the optional ones. A sold out item has no sections: the sold out
/// block and its similar items instead.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.item, required this.flavorsKey});

  final MenuItem item;
  final GlobalKey<ItemFlavorsSectionState> flavorsKey;

  /// The gap above each section, off the spacing scale, from the design.
  static const _sectionGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (item.isSoldOut) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ItemInfoBlock(item: item, now: now, soldOut: true),
          Padding(
            padding: const EdgeInsets.only(bottom: HikaSpacing.xxl),
            child:
                BlocSelector<ItemDetailsBloc, ItemDetailsState, List<MenuItem>>(
                  selector: (state) => state.similar,
                  builder: (context, similar) => ItemSoldOutBlock(
                    similar: similar,
                    now: now,
                    onSimilarTap: (other) => unawaited(
                      context.pushNamed(
                        AppRoutes.itemName,
                        pathParameters: {'id': other.id},
                      ),
                    ),
                  ),
                ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ItemInfoBlock(item: item, now: now),
        const _SizeSwapNotice(),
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
        Padding(
          padding: const EdgeInsets.only(
            top: _sectionGap,
            bottom: HikaSpacing.xxl,
          ),
          child: ItemNotesRow(
            // Read once: from then on the field holds the note.
            note: context.read<ItemDetailsBloc>().state.selection?.note ?? '',
            onChanged: (note) =>
                context.read<ItemDetailsBloc>().add(ItemNoteChanged(note)),
          ),
        ),
      ],
    );
  }
}

/// The notice over the sizes that the edited line's size was out (P1), while
/// the size picked in its place is still the selected one.
class _SizeSwapNotice extends StatelessWidget {
  const _SizeSwapNotice();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ItemDetailsBloc, ItemDetailsState, SizeSwap?>(
      selector: (state) => switch (state.sizeSwap) {
        final swap? when swap.picked == state.selection?.size => swap,
        _ => null,
      },
      builder: (context, swap) => swap == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: HikaSpacing.lg),
              child: ItemSizeSwapNotice(swap: swap),
            ),
    );
  }
}
