import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';

/// Tabs (design `HO-C-Controls`, `M1-Selections`), a themed Material [TabBar]
/// (decision 1 in `05-selections.md`).
///
/// [HikaTabs.menu]: scrollable menu sections, indicator under the label,
/// active `primaryDeep`. [HikaTabs.page]: equal-width page tabs, indicator
/// under the whole tab, active `textPrimary`.
/// The caller owns the [controller]; null uses the [DefaultTabController].
/// 48 high, so it fits `AppBar.bottom`.
class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
  const HikaTabs.menu({required this.labels, this.controller, super.key})
    : _menu = true;

  const HikaTabs.page({required this.labels, this.controller, super.key})
    : _menu = false;

  final List<String> labels;
  final TabController? controller;
  final bool _menu;

  static const height = 48.0;
  static const _indicatorHeight = 3.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;

    return TabBar(
      controller: controller,
      tabs: [for (final label in labels) Tab(text: label)],
      isScrollable: _menu,
      tabAlignment: _menu ? TabAlignment.start : TabAlignment.fill,
      padding: _menu
          ? const EdgeInsets.symmetric(horizontal: HikaSpacing.xs)
          : EdgeInsets.zero,
      labelPadding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
      indicatorSize: _menu
          ? TabBarIndicatorSize.label
          : TabBarIndicatorSize.tab,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(width: _indicatorHeight, color: c.primary),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(_indicatorHeight),
        ),
      ),
      dividerColor: c.border,
      dividerHeight: 1,
      labelColor: _menu ? c.primaryDeep : c.textPrimary,
      labelStyle: t.bodySemibold,
      unselectedLabelColor: c.textSecondary,
      unselectedLabelStyle: t.bodyStrong,
      // The design has no splash or press overlay on tabs.
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }
}
