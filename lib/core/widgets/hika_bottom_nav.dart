import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_colors.dart';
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
/// [cartCount] (items, not lines) shows on the cart tab above 0.
/// [hasActiveOrder] puts a dot on the orders tab. Both are read in the tab
/// label.
class HikaBottomNav extends StatelessWidget {
  const HikaBottomNav({
    required this.currentTab,
    required this.onTap,
    this.cartCount = 0,
    this.hasActiveOrder = false,
    super.key,
  }) : assert(cartCount >= 0, 'cartCount is an item count');

  final HikaNavTab? currentTab;
  final ValueChanged<HikaNavTab> onTap;
  final int cartCount;
  final bool hasActiveOrder;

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
                  child: _tab(tab, active: tab == currentTab, l10n: l10n, c: c),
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
    final (marker, spokenLabel) = switch (tab) {
      HikaNavTab.cart => (
        cartCount > 0
            ? PositionedDirectional(
                top: -4,
                // «99+» is wider, so it moves 6 to the edge (design).
                end: cartCount > HikaCountBadge.maxCount ? 0 : 6,
                child: ExcludeSemantics(
                  child: HikaCountBadge(count: cartCount, ringColor: c.surface),
                ),
              )
            : null,
        l10n.navCartItems(cartCount),
      ),
      HikaNavTab.orders when hasActiveOrder => (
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
      onTap: () => onTap(tab),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.active,
    required this.marker,
    required this.spokenLabel,
    required this.onTap,
  });

  final HikaNavTab tab;
  final bool active;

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
