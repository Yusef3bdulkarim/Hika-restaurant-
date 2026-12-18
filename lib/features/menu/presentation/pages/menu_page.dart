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
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/card_row.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/hika_tabs.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_sections.dart';
import '../bloc/menu_bloc.dart';
import '../widgets/best_seller_card.dart';
import '../widgets/closed_banner.dart';
import '../widgets/item_add_button.dart';
import '../widgets/meal_card.dart';
import '../widgets/menu_item_row.dart';
import '../widgets/menu_section_header.dart';
import '../widgets/menu_skeleton.dart';

/// The Menu tab (design `M4-11`): the «القائمة» header and the
/// [ClosedBanner] over the live menu, one block per [MenuSection] in the
/// order the [MenuBloc] gives. The banner shows in every menu state.
///
/// [initialCategoryId] (`/menu?category=<id>`) opens the list once at that
/// category, as soon as there is a menu to show, with no scroll to be seen;
/// an id that is not on the menu opens it at the top. The page then goes to
/// plain `/menu`, so the same category can be asked for again while the tab
/// is still alive.
class MenuPage extends StatefulWidget {
  const MenuPage({this.initialCategoryId, super.key});

  final String? initialCategoryId;

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  /// The category to open, until the content takes it. Kept here, not in the
  /// content, so it waits for the first menu and is not used again when a
  /// retry builds the content anew.
  String? _pendingCategoryId;

  @override
  void initState() {
    super.initState();
    _receiveCategory();
  }

  @override
  void didUpdateWidget(MenuPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      _receiveCategory();
    }
  }

  void _receiveCategory() {
    final id = widget.initialCategoryId;
    if (id == null) return;
    _pendingCategoryId = id;
    // The router cannot navigate while it builds this page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRoutes.menuName);
    });
  }

  String? _takePendingCategory() {
    final id = _pendingCategoryId;
    _pendingCategoryId = null;
    return id;
  }

  void _retry() => context.read<MenuBloc>().add(const MenuRetried());

  @override
  Widget build(BuildContext context) {
    // No app bar here, and Home leaves light icons behind it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _MenuHeader(),
              const ClosedBanner(),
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
                      takePendingCategory: _takePendingCategory,
                    ),
                    ViewStatus.empty => const _MenuEmpty(),
                    ViewStatus.offlineEmpty => OfflineFullScreen(
                      message: AppLocalizations.of(context).menuOfflineMessage,
                      onRetry: _retry,
                    ),
                    ViewStatus.error => ErrorFullScreen(
                      title: AppLocalizations.of(context).menuErrorTitle,
                      message: AppLocalizations.of(context).menuErrorMessage,
                      onRetry: _retry,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: HikaAppBar.height,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: HikaSpacing.screenMargin,
          end: HikaSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.navMenu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.h1.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            HikaIconButton.bare(
              icon: HikaIcons.search,
              semanticLabel: l10n.searchInMenu,
              onPressed: () =>
                  unawaited(context.pushNamed(AppRoutes.searchName)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The section tabs pinned over the sections list.
///
/// A tab tap scrolls its section to the top; a scroll moves the active tab
/// to the last section whose top has reached the top of the list (the last
/// tab once the list is at its end). The tab controller is made again only
/// when the tab count changes, so a live menu update keeps the scroll offset.
class _MenuContent extends StatefulWidget {
  const _MenuContent({
    required this.sections,
    required this.now,
    required this.takePendingCategory,
  });

  final List<MenuSection> sections;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  /// Gives the id of the category to open, once; null when there is none.
  final ValueGetter<String?> takePendingCategory;

  @override
  State<_MenuContent> createState() => _MenuContentState();
}

class _MenuContentState extends State<_MenuContent>
    with TickerProviderStateMixin {
  final _scroll = _LandingScrollController();
  late TabController _tabs;

  /// One key per section, by section id, to find where it starts.
  final _sectionKeys = <Object, GlobalKey>{};

  /// Set while a tab tap scrolls the list; the scroll spy waits until then.
  /// A touch on the list ends the animation, and with it the wait.
  Object? _tabScroll;

  /// True while the scroll spy sets the tab index.
  bool _spyMovesTab = false;

  @override
  void initState() {
    super.initState();
    _tabs = _newTabs(initialIndex: 0);
    _scroll.addListener(_onScroll);
    _takePendingCategory();
  }

  @override
  void didUpdateWidget(_MenuContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sections != oldWidget.sections) _takeSections();
    _takePendingCategory();
  }

  void _takeSections() {
    final ids = {for (final s in widget.sections) _sectionId(s)};
    _sectionKeys.removeWhere((id, _) => !ids.contains(id));
    if (widget.sections.length != _tabs.length) {
      _replaceTabs(_tabs.index.clamp(0, widget.sections.length - 1));
    }
    // Sections may have moved under the current offset.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _tabScroll == null) _syncTabToScroll();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _tabs.dispose();
    super.dispose();
  }

  TabController _newTabs({required int initialIndex}) => TabController(
    length: widget.sections.length,
    initialIndex: initialIndex,
    vsync: this,
  )..addListener(_onTabChanged);

  /// A new controller at [index]: the tab bar moves to it with no animation.
  void _replaceTabs(int index) {
    final old = _tabs;
    _tabs = _newTabs(initialIndex: index);
    // The tab bar lets go of the old controller in this frame's build.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  static Object _sectionId(MenuSection section) => switch (section) {
    MealsSection() => MealsSection,
    BestSellersSection() => BestSellersSection,
    CategorySection(:final category) => category.id,
  };

  GlobalKey _keyFor(MenuSection section) =>
      _sectionKeys.putIfAbsent(_sectionId(section), GlobalKey.new);

  /// The scroll offset at which section [index] starts, null before layout.
  double? _sectionStart(int index) {
    final key = _sectionKeys[_sectionId(widget.sections[index])];
    final sliver = key?.currentContext?.findRenderObject();
    if (sliver is! RenderSliver || !sliver.attached) return null;
    return sliver.constraints.precedingScrollExtent;
  }

  /// [_sectionStart] kept inside the scroll range.
  double? _scrollTargetFor(int index) {
    final start = _sectionStart(index);
    if (start == null || !_scroll.hasClients) return null;
    final position = _scroll.position;
    return start.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  /// Opens the list at the category the page was asked for, if there is one,
  /// in the frame it is asked: its tab is chosen and the list is laid out on
  /// the section before it is painted, so neither the old place nor a scroll
  /// is seen. An id that is not on the menu opens the first section.
  void _takePendingCategory() {
    final id = widget.takePendingCategory();
    if (id == null) return;
    final found = widget.sections.indexWhere((s) => _sectionId(s) == id);
    final index = found == -1 ? 0 : found;
    // A new index would slide the tab bar there.
    if (index != _tabs.index) _replaceTabs(index);
    _scroll.land(
      () => index < widget.sections.length ? _sectionStart(index) : null,
    );
    // A fling or a tab tap scroll still running (only paused while the tab
    // was hidden) would take the list away on its next tick. Stopped after
    // the frame: stopping it sends scroll notifications, not allowed in build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        (_scroll.position as _LandingScrollPosition).goIdle();
      }
    });
  }

  /// Only a tap scrolls the list. The tab bar's animation after a tap can
  /// still be running when the scroll spy moves the index, which reads as
  /// [TabController.indexIsChanging] too.
  void _onTabChanged() {
    if (_tabs.indexIsChanging && !_spyMovesTab) _scrollToSection(_tabs.index);
  }

  /// Scrolls section [index] to the top of the list.
  ///
  /// A section more than one screen away is not animated the whole way:
  /// that builds many rows per frame and stutters. The list jumps to one
  /// screen before it (after it, going up), waits a frame so the rows there
  /// are built and the start is measured again, then animates the rest.
  Future<void> _scrollToSection(int index) async {
    var target = _scrollTargetFor(index);
    if (target == null) return;
    final token = Object();
    _tabScroll = token;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      final gap = target - _scroll.offset;
      final screen = _scroll.position.viewportDimension;
      if (gap.abs() > screen) {
        _scroll.jumpTo(target - screen * gap.sign);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || _tabScroll != token) return;
        final measured = _scrollTargetFor(index);
        // The section is gone, or a touch took the list during the wait:
        // leave it there.
        if (measured == null || _scroll.position.isScrollingNotifier.value) {
          _tabScroll = null;
          return;
        }
        target = measured;
      }
      await _scroll.animateTo(
        target,
        duration: HikaMotion.moment,
        curve: Curves.easeInOutCubic,
      );
    }
    if (!mounted || _tabScroll != token) return;
    // A touch stopped the animation short of the target: leave it there.
    // Otherwise rows not built yet were measured by estimate: land on the
    // real start.
    final settled = _scrollTargetFor(index);
    if ((_scroll.offset - target).abs() <= 0.5 &&
        settled != null &&
        (settled - _scroll.offset).abs() > 0.5) {
      _scroll.jumpTo(settled);
    }
    _tabScroll = null;
  }

  void _onScroll() {
    if (_tabScroll == null && !_scroll.isLanding) _syncTabToScroll();
  }

  void _syncTabToScroll() {
    if (!_scroll.hasClients || _tabs.length == 0) return;
    final position = _scroll.position;
    var active = 0;
    if (position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - 1) {
      active = _tabs.length - 1;
    } else {
      for (var i = 1; i < _tabs.length; i++) {
        final start = _sectionStart(i);
        if (start == null || start > position.pixels + 1) break;
        active = i;
      }
    }
    if (active == _tabs.index) return;
    _spyMovesTab = true;
    _tabs.index = active;
    _spyMovesTab = false;
  }

  String _tabLabel(AppLocalizations l10n, MenuSection section) =>
      switch (section) {
        MealsSection() => l10n.menuSectionMeals,
        BestSellersSection() => l10n.menuSectionBestSellers,
        CategorySection(:final category) => category.name,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = widget.sections;
    final now = widget.now;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HikaTabs.menu(
          controller: _tabs,
          labels: [for (final s in sections) _tabLabel(l10n, s)],
        ),
        Expanded(
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              for (final section in sections)
                switch (section) {
                  MealsSection() => _MealsSection(
                    section,
                    now: now,
                    key: _keyFor(section),
                  ),
                  BestSellersSection() => _BestSellersSection(
                    section,
                    now: now,
                    key: _keyFor(section),
                  ),
                  CategorySection() => _CategorySection(
                    section,
                    now: now,
                    key: _keyFor(section),
                  ),
                },
            ],
          ),
        ),
      ],
    );
  }
}

/// A scroll controller that can open its list at a place known only once the
/// list is laid out ([land]), in the frame it is asked: the list is laid out
/// there before it is painted, with no frame at the old place and no scroll.
class _LandingScrollController extends ScrollController {
  ValueGetter<double?>? _landing;

  /// True from [land] until the list stands where it was asked.
  bool get isLanding => _landing != null;

  /// Puts the list at the offset [start] gives, kept in the scroll range.
  /// [start] is read after each layout: rows not built yet are measured by
  /// estimate, so the list is laid out again until the offset holds.
  void land(ValueGetter<double?> start) {
    _landing = start;
    for (final position in positions) {
      (position as _LandingScrollPosition).layOutAgain();
    }
  }

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _LandingScrollPosition(
    controller: this,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

class _LandingScrollPosition extends ScrollPositionWithSingleContext {
  _LandingScrollPosition({
    required this.controller,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final _LandingScrollController controller;

  /// Layouts that moved the offset for the current landing.
  int _tries = 0;

  /// More would mean the estimates never settle: the list stays where the
  /// last one put it.
  static const _maxTries = 4;

  /// The list listens to its offset and is laid out again.
  void layOutAgain() {
    _tries = 0;
    notifyListeners();
  }

  /// Called by the list after each layout. Returning false lays it out again
  /// at the corrected offset, still before the frame is painted.
  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final start = controller._landing?.call();
    var landed = true;
    if (start != null && _tries < _maxTries) {
      final target = start.clamp(minScrollExtent, maxScrollExtent);
      if ((target - pixels).abs() > 0.5) {
        correctPixels(target);
        _tries++;
        landed = false;
      }
    }
    if (landed) controller._landing = null;
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent) &&
        landed;
  }
}

/// The meals row, then the best sellers header and row when there are any.
/// One sliver with one key, so the «الوجبات» tab stays active over both rows.
class _MealsSection extends StatelessWidget {
  const _MealsSection(this.section, {required this.now, super.key});

  final MealsSection section;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final meals = section.meals;
    final bestSellers = section.bestSellers;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: MenuSectionHeader(
            title: l10n.menuSectionMeals,
            count: l10n.menuMealsCount(meals.length),
          ),
        ),
        SliverToBoxAdapter(
          child: CardRow(
            children: [
              for (final meal in meals)
                MealCard(
                  key: ValueKey(meal.id),
                  meal: meal,
                  // A meal has parts to pick, so its `+` opens the page too.
                  trailing: HikaIconButton.tint(
                    icon: HikaIcons.plus,
                    semanticLabel: l10n.menuChooseMealParts(meal.name),
                    onPressed: () => _openMeal(context, meal),
                  ),
                  onTap: () => _openMeal(context, meal),
                ),
            ],
          ),
        ),
        if (bestSellers.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: MenuSectionHeader(title: l10n.menuSectionBestSellers),
          ),
          SliverToBoxAdapter(
            child: _BestSellersRow(items: bestSellers, now: now),
          ),
        ],
      ],
    );
  }
}

class _BestSellersSection extends StatelessWidget {
  const _BestSellersSection(this.section, {required this.now, super.key});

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
          child: _BestSellersRow(items: section.items, now: now),
        ),
      ],
    );
  }
}

/// The best seller cards, under «الوجبات» or in their own section.
class _BestSellersRow extends StatelessWidget {
  const _BestSellersRow({required this.items, required this.now});

  final List<MenuItem> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return CardRow(
      children: [
        for (final item in items)
          BestSellerCard(
            key: ValueKey(item.id),
            item: item,
            now: now,
            trailing: ItemAddButton(
              item: item,
              now: now,
              onOpen: () => _openItem(context, item),
            ),
            onTap: () => _openItem(context, item),
          ),
      ],
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection(this.section, {required this.now, super.key});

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
          itemBuilder: (context, i) => MenuItemRow(
            key: ValueKey(items[i].id),
            item: items[i],
            now: now,
            trailing: ItemAddButton(
              item: items[i],
              now: now,
              onOpen: () => _openItem(context, items[i]),
            ),
            onTap: () => _openItem(context, items[i]),
          ),
        ),
      ],
    );
  }
}

void _openItem(BuildContext context, MenuItem item) => unawaited(
  context.pushNamed(AppRoutes.itemName, pathParameters: {'id': item.id}),
);

void _openMeal(BuildContext context, Meal meal) => unawaited(
  context.pushNamed(AppRoutes.mealName, pathParameters: {'id': meal.id}),
);
