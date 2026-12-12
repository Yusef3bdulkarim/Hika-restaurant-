import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_colors.dart';
import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_badge.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// The 5 main tabs, in nav order (start to end).
enum HikaNavTab {
  home(HikaIcons.home),
  menu(HikaIcons.menu),
  cart(HikaIcons.cart),
  orders(HikaIcons.orders),
  account(HikaIcons.profile);

  const HikaNavTab(this.icon);

  final HikaIcons icon;

  String label(AppLocalizations l10n) => switch (this) {
    HikaNavTab.home => l10n.navHome,
    HikaNavTab.menu => l10n.navMenu,
    HikaNavTab.cart => l10n.navCart,
    HikaNavTab.orders => l10n.navOrders,
    HikaNavTab.account => l10n.navAccount,
  };
}

/// The bottom nav (design `M1-Navigation`): 64 + the bottom safe area,
/// 5 equal tabs on `surface` with a top `border`.
///
/// The [currentTab] gets a `primaryTint` pill, the fill icon and a
/// `primary` label. A null [currentTab] shows no active tab (confirm screen,
/// `HO-00-Decisions`).
/// [cartCount] (items, not lines) shows on the cart tab above 0 and pulses
/// when it goes up for the same [cartOwner] (no pulse with reduced motion).
/// [hasActiveOrder] puts a dot on the orders tab. Both are read in the tab
/// label. [cartTabKey] goes on the cart tab's icon pill.
class HikaBottomNav extends StatefulWidget {
  const HikaBottomNav({
    required this.currentTab,
    required this.onTap,
    this.cartCount = 0,
    this.cartOwner,
    this.hasActiveOrder = false,
    this.cartTabKey,
    super.key,
  }) : assert(cartCount >= 0, 'cartCount is an item count');

  final HikaNavTab? currentTab;
  final ValueChanged<HikaNavTab> onTap;
  final int cartCount;

  /// Whose cart [cartCount] counts. A rise that comes with a new owner is a
  /// loaded cart, not an add, so it does not pulse.
  final Object? cartOwner;
  final bool hasActiveOrder;

  /// Finds the cart tab on screen: an item added from a list flies to it.
  final Key? cartTabKey;

  @override
  State<HikaBottomNav> createState() => _HikaBottomNavState();
}

class _HikaBottomNavState extends State<HikaBottomNav>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: HikaMotion.moment,
  );

  /// 0 = at rest, 1 = the pulse peak: up with the spring, then back.
  late final _pulse = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: 1,
      ).chain(CurveTween(curve: HikaMotion.spring)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 1,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(HikaBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cartCount > oldWidget.cartCount &&
        widget.cartOwner == oldWidget.cartOwner &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: SizedBox(
          height: HikaSpacing.bottomNavHeight,
          child: Row(
            children: [
              for (final tab in HikaNavTab.values)
                Expanded(
                  child: _tab(
                    tab,
                    active: tab == widget.currentTab,
                    l10n: l10n,
                    c: c,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(
    HikaNavTab tab, {
    required bool active,
    required AppLocalizations l10n,
    required HikaColors c,
  }) {
    final cartCount = widget.cartCount;
    final (marker, spokenLabel) = switch (tab) {
      HikaNavTab.cart => (
        cartCount > 0
            ? PositionedDirectional(
                top: -4,
                // «99+» is wider, so it moves 6 to the edge (design).
                end: cartCount > HikaCountBadge.maxCount ? 0 : 6,
                child: ExcludeSemantics(
                  child: _CartBadge(count: cartCount, pulse: _pulse),
                ),
              )
            : null,
        l10n.navCartItems(cartCount),
      ),
      HikaNavTab.orders when widget.hasActiveOrder => (
        PositionedDirectional(
          top: 2,
          end: 14,
          child: ExcludeSemantics(
            child: _Dot(ringColor: active ? c.primaryTint : c.surface),
          ),
        ),
        l10n.navOrdersActive,
      ),
      _ => (null, null),
    };
    return _Tab(
      tab: tab,
      active: active,
      marker: marker,
      spokenLabel: spokenLabel,
      pillKey: tab == HikaNavTab.cart ? widget.cartTabKey : null,
      onTap: () => widget.onTap(tab),
    );
  }
}

/// The cart count with its 2 `surface` ring. At the [pulse] peak it scales to
/// 1.15 with a 5 `primaryTint` ring outside (design `M4-11` fly).
class _CartBadge extends StatelessWidget {
  const _CartBadge({required this.count, required this.pulse});

  final int count;
  final Animation<double> pulse;

  static const _peakScale = 1.15;
  static const _peakRing = 5.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final t = pulse.value;
        return Transform.scale(
          scale: 1 + (_peakScale - 1) * t,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              shadows: [
                BoxShadow(color: c.primaryTint, spreadRadius: _peakRing * t),
              ],
            ),
            child: child,
          ),
        );
      },
      child: HikaCountBadge(count: count, ringColor: c.surface),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.active,
    required this.marker,
    required this.spokenLabel,
    required this.pillKey,
    required this.onTap,
  });

  final HikaNavTab tab;
  final bool active;

  /// On the icon pill.
  final Key? pillKey;

  /// The count or the dot, positioned on the pill, hidden from screen readers
  /// (the [spokenLabel] says it).
  final Widget? marker;

  /// Replaces the label for screen readers, null = the label.
  final String? spokenLabel;
  final VoidCallback onTap;

  static const _pillSize = Size(56, 32);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final color = active ? c.primary : c.textSecondary;
    return HikaPressable(
      onTap: onTap,
      // `selected` and the label stay inside, so MergeSemantics joins them.
      builder: (context, _) => Semantics(
        selected: active,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: HikaSpacing.xs,
          children: [
            Container(
              key: pillKey,
              width: _pillSize.width,
              height: _pillSize.height,
              decoration: BoxDecoration(
                color: active ? c.primaryTint : null,
                borderRadius: BorderRadius.circular(HikaRadii.full),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  HikaIcon(tab.icon, filled: active, color: color),
                  ?marker,
                ],
              ),
            ),
            Text(
              tab.label(AppLocalizations.of(context)),
              semanticsLabel: spokenLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: (active ? t.captionSemibold : t.captionStrong).copyWith(
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The 10 orders dot, `primary` with a 2 ring.
class _Dot extends StatelessWidget {
  const _Dot({required this.ringColor});

  final Color ringColor;

  static const size = 10.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 2),
      ),
    );
  }
}
