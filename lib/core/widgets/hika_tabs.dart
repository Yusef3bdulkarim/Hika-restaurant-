import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_badge.dart';

/// Tabs (design `HO-C-Controls`, `M1-Selections`), a themed Material [TabBar]
/// (decision 1 in `05-selections.md`).
///
/// [HikaTabs.menu]: scrollable menu sections, indicator under the label,
/// active `primaryDeep`. [HikaTabs.page]: equal-width page tabs, indicator
/// under the whole tab, active `textPrimary`.
/// The caller owns the [controller]; null uses the [DefaultTabController].
/// 48 high, so it fits `AppBar.bottom`.
/// Page tabs can show [counts] («الحالية 1»): one per label, null or 0 = none.
class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
  const HikaTabs.menu({required this.labels, this.controller, super.key})
    : _menu = true,
      counts = null;

  const HikaTabs.page({
    required this.labels,
    this.controller,
    this.counts,
    super.key,
  }) : _menu = false;

  final List<String> labels;
  final TabController? controller;
  final List<int?>? counts;
  final bool _menu;

  static const height = 48.0;
  static const _indicatorHeight = 3.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final counts = this.counts;
    assert(
      counts == null || counts.length == labels.length,
      'counts needs one entry per label',
    );

    return TabBar(
      controller: controller,
      tabs: [
        for (final (i, label) in labels.indexed)
          _tab(label, counts == null ? null : counts[i]),
      ],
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

  static Widget _tab(String label, int? count) {
    if (count == null || count <= 0) return Tab(text: label);
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: HikaSpacing.inline,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          HikaCountBadge(count: count),
        ],
      ),
    );
  }
}
