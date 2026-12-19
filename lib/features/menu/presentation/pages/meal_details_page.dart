import 'dart:async';

import 'package:flutter/foundation.dart';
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
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/presentation/add_to_cart.dart';
import '../../domain/entities/meal.dart';
import '../../domain/utils/meal_display.dart';
import '../../domain/utils/meal_pricing.dart';
import '../bloc/meal_details_bloc.dart';
import '../widgets/item_bottom_bar.dart';
import '../widgets/item_collapsed_bar.dart';
import '../widgets/item_details_skeleton.dart';
import '../widgets/item_notes_row.dart';
import '../widgets/item_stage_hero.dart';
import '../widgets/meal_info_block.dart';
import '../widgets/meal_slots_section.dart';
import '../widgets/meal_sold_out_block.dart';
import '../widgets/meal_swap_notice.dart';
import '../widgets/meal_swap_sheet.dart';

/// The meal page (design `M4-13`): the cream stage, the sheet over it and
/// the collapsed bar once the stage has scrolled away. Every state keeps a
/// round back button at the top start. No favorite heart (D4).
///
/// With [editing] the button saves the choices over that cart line (design
/// `M4-13-Edit`), and the sheet of its part that is out opens by itself (E4).
class MealDetailsPage extends StatelessWidget {
  const MealDetailsPage({this.editing, super.key});

  /// The cart line being edited, null to add a new one.
  final MealLine? editing;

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
              _MealContent(meal: meal, editing: editing),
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
  const _MealContent({required this.meal, required this.editing});

  final Meal meal;
  final MealLine? editing;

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

  /// Adds the line, or saves it over the edited one, behind the account gate,
  /// then closes the page (A11, E10).
  ///
  /// The line is built from the live meal and selection once the gate is
  /// passed, so a price change while it was open is added at the new price
  /// and a meal that went out adds nothing.
  Future<void> _add() async {
    final state = context.read<MealDetailsBloc>().state;
    final (meal, selection) = (state.meal, state.selection);
    if (meal == null || selection == null || meal.isOut) return;
    final added = await addToCart(context, () {
      final live = context.read<MealDetailsBloc>().state;
      return switch ((live.meal, live.selection)) {
        (final meal?, final selection?) when !meal.isOut => toMealLine(
          meal,
          selection,
        ),
        _ => null,
      };
    }, replacing: widget.editing?.key);
    if (added && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    SliverToBoxAdapter(child: _StageAndSheet(meal: meal)),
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
                  builder: (context, shown, _) => shown
                      ? ItemCollapsedBar(
                          name: meal.name,
                          imageUrl: meal.imageUrl,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        if (!meal.isOut)
          BlocSelector<
            MealDetailsBloc,
            MealDetailsState,
            ({int qty, int total})?
          >(
            selector: (state) => switch (state.selection) {
              final selection? => (
                qty: selection.qty,
                total: mealTotalPrice(meal, selection),
              ),
              // No selection yet: nothing to add.
              null => null,
            },
            builder: (context, bar) => switch (bar) {
              final bar? => ItemBottomBar(
                qty: bar.qty,
                total: bar.total,
                // A meal has no flavors to pick: never missing.
                missing: 0,
                onQtyChanged: (qty) =>
                    context.read<MealDetailsBloc>().add(MealQtyChanged(qty)),
                onAdd: _add,
                onMissingTap: () {},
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HikaSpacing.lg,
                HikaSpacing.xl,
                HikaSpacing.lg,
                HikaSpacing.xxl,
              ),
              child: _SheetBody(meal: meal),
            ),
          ),
        ),
      ],
    );
  }
}

/// The sheet content: the info block, one notice per auto swap, the slot
/// rows, then the notes row. The top part follows only the picks and the
/// swaps. A meal out has read only rows, no notices and no notes.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.meal});

  final Meal meal;

  /// Off the spacing scale, from the design.
  static const _sectionGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final isOut = meal.isOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MealPicks(meal: meal),
        if (!isOut)
          Padding(
            padding: const EdgeInsets.only(top: _sectionGap),
            child: ItemNotesRow(
              // Read once: from then on the field holds the note.
              note: context.read<MealDetailsBloc>().state.selection?.note ?? '',
              onChanged: (note) =>
                  context.read<MealDetailsBloc>().add(MealNoteChanged(note)),
            ),
          ),
      ],
    );
  }
}

/// The info block, one notice per auto swap (or, for a meal out, the out
/// line and the other meals) and the slot rows. Follows only the picks, the
/// swaps and the other meals.
///
/// Opens the swap sheet of the state's `openSlot` by itself, once the page is
/// in place (E4).
class _MealPicks extends StatefulWidget {
  const _MealPicks({required this.meal});

  final Meal meal;

  @override
  State<_MealPicks> createState() => _MealPicksState();
}

class _MealPicksState extends State<_MealPicks> {
  /// The page's entrance, while the slot to open waits for its end.
  Animation<double>? _entrance;

  @override
  void initState() {
    super.initState();
    // The bloc sets the slot only with the first content, so it is never set
    // later than this.
    if (context.read<MealDetailsBloc>().state.openSlot == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _awaitEntrance());
  }

  @override
  void dispose() {
    _entrance?.removeStatusListener(_onEntranceStatus);
    super.dispose();
  }

  void _awaitEntrance() {
    if (!mounted) return;
    final entrance = ModalRoute.of(context)?.animation;
    if (entrance == null || entrance.isCompleted) {
      _openSlot();
      return;
    }
    _entrance = entrance..addStatusListener(_onEntranceStatus);
  }

  void _onEntranceStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    _entrance?.removeStatusListener(_onEntranceStatus);
    _entrance = null;
    _openSlot();
  }

  /// Read from the live state: a menu update can clear the slot while the page
  /// comes in. Nothing opens over a page or a sheet the user has opened.
  void _openSlot() {
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    final bloc = context.read<MealDetailsBloc>();
    final MealDetailsState(:meal, :selection, :openSlot) = bloc.state;
    if (meal == null || selection == null || openSlot == null) return;
    bloc.add(const MealSlotOpened());
    unawaited(
      _changePick(openSlot, meal.slots[openSlot], selection.picks[openSlot]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    final isOut = meal.isOut;
    return BlocBuilder<MealDetailsBloc, MealDetailsState>(
      buildWhen: (previous, current) =>
          !listEquals(previous.selection?.picks, current.selection?.picks) ||
          !listEquals(previous.swaps, current.swaps) ||
          !listEquals(previous.others, current.others),
      builder: (context, state) {
        final selection = state.selection;
        // The bloc sets a selection with every meal.
        if (selection == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MealInfoBlock(meal: meal, picks: selection.picks, isOut: isOut),
            if (isOut)
              MealSoldOutBlock(
                others: state.others,
                onOtherTap: (other) => unawaited(
                  context.pushNamed(
                    AppRoutes.mealName,
                    pathParameters: {'id': other.id},
                  ),
                ),
              ),
            for (final swap in state.swaps)
              Padding(
                padding: const EdgeInsets.only(top: HikaSpacing.lg),
                child: MealSwapNotice(swap: swap),
              ),
            Padding(
              padding: const EdgeInsets.only(top: _SheetBody._sectionGap),
              child: MealSlotsSection(
                slots: meal.slots,
                picks: selection.picks,
                onChange: isOut
                    ? null
                    : (i) => _changePick(i, meal.slots[i], selection.picks[i]),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Opens the swap sheet of [slot], at [slotIndex], and sends the pick.
  Future<void> _changePick(
    int slotIndex,
    MealSlot slot,
    MealOption current,
  ) async {
    final picked = await showMealSwapSheet(
      context,
      slot: slot,
      current: current,
    );
    if (picked == null || !mounted) return;
    context.read<MealDetailsBloc>().add(MealPickChosen(slotIndex, picked));
  }
}
