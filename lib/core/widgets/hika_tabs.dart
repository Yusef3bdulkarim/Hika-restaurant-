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
/// Page tabs can show [sublabels] under the label («الخميس 22 أكتوبر», design
/// `M5-17`): one per label, null = none; any list makes the tabs 60 high.
class HikaTabs extends StatelessWidget implements PreferredSizeWidget {
  const HikaTabs.menu({required this.labels, this.controller, super.key})
    : _menu = true,
      counts = null,
      sublabels = null;

  const HikaTabs.page({
    required this.labels,
    this.controller,
    this.counts,
    this.sublabels,
    super.key,
  }) : _menu = false;

  final List<String> labels;
  final TabController? controller;
  final List<int?>? counts;
  final List<String?>? sublabels;
  final bool _menu;

  static const height = 48.0;
  static const heightWithSublabels = 60.0;
  static const _indicatorHeight = 3.0;

  /// [TabBar] adds its default `indicatorWeight` to the height of every [Tab].
  static const _tabBarIndicatorWeight = 2.0;

  @override
  Size get preferredSize =>
      Size.fromHeight(sublabels == null ? height : heightWithSublabels);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final counts = this.counts;
    final sublabels = this.sublabels;
    assert(
      counts == null || counts.length == labels.length,
      'counts needs one entry per label',
    );
    assert(
      sublabels == null || sublabels.length == labels.length,
      'sublabels needs one entry per label',
    );
    final sublabelStyle = t.caption.copyWith(color: c.textSecondary);

    return TabBar(
      controller: controller,
      tabs: [
        for (final (i, label) in labels.indexed)
          if (sublabels == null)
            _tab(label, counts == null ? null : counts[i])
          else
            _tabWithSublabel(
              label,
              counts == null ? null : counts[i],
              sublabels[i],
              sublabelStyle,
            ),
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
    return Tab(child: _labelWithCount(label, count));
  }

  /// Label over the sublabel; a null sublabel keeps the same height, so the
  /// tabs of one bar line up.
  static Widget _tabWithSublabel(
    String label,
    int? count,
    String? sublabel,
    TextStyle sublabelStyle,
  ) {
    return Tab(
      height: heightWithSublabels - _tabBarIndicatorWeight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (count == null || count <= 0)
            // Same as [Tab.text]: one line that fades instead of wrapping.
            Text(label, softWrap: false, overflow: TextOverflow.fade)
          else
            _labelWithCount(label, count),
          if (sublabel != null)
            Text(
              sublabel,
              style: sublabelStyle,
              softWrap: false,
              overflow: TextOverflow.fade,
            ),
        ],
      ),
    );
  }

  static Widget _labelWithCount(String label, int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: HikaSpacing.inline,
      children: [
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        HikaCountBadge(count: count),
      ],
    );
  }
}
