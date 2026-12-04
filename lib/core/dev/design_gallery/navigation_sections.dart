import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_app_bar.dart';
import '../../widgets/hika_bottom_nav.dart';
import '../../widgets/hika_icon.dart';
import '../../widgets/hika_icon_button.dart';
import '../../widgets/hika_segmented.dart';
import '../../widgets/hika_switch.dart';
import 'gallery_section.dart';

/// App bar with and without actions, bottom nav with tab, count and dot
/// pickers, and with no active tab.
class NavigationSection extends StatelessWidget {
  const NavigationSection({super.key});

  static void _noop() {}

  static void _noTab(HikaNavTab _) {}

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Navigation',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CanPop(child: HikaAppBar(title: 'العناوين')),
          SizedBox(height: HikaSpacing.md),
          _CanPop(
            child: HikaAppBar(
              title: 'طلب رقم 1042',
              actions: [
                HikaIconButton.bare(
                  icon: HikaIcons.phone,
                  semanticLabel: 'الاتصال بالمطعم',
                  onPressed: _noop,
                ),
                HikaIconButton.bare(
                  icon: HikaIcons.more,
                  semanticLabel: 'المزيد',
                  onPressed: _noop,
                ),
              ],
            ),
          ),
          SizedBox(height: HikaSpacing.md),
          HikaAppBar(title: 'حسابي'),
          SizedBox(height: HikaSpacing.md),
          _NavPicker(),
          SizedBox(height: HikaSpacing.md),
          _NoSafeArea(child: HikaBottomNav(currentTab: null, onTap: _noTab)),
        ],
      ),
    );
  }
}

/// Puts [child] on a 2nd route of its own navigator so the app bar shows
/// back. Back does nothing here (`PopScope`), so the demo stays.
class _CanPop extends StatelessWidget {
  const _CanPop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: HikaAppBar.height,
      child: Navigator(
        onGenerateInitialRoutes: (_, _) => [
          PageRouteBuilder<void>(pageBuilder: (_, _, _) => const SizedBox()),
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => PopScope(canPop: false, child: child),
          ),
        ],
      ),
    );
  }
}

/// A bottom nav whose tabs switch on tap, with a cart count picker and an
/// active order switch.
class _NavPicker extends StatefulWidget {
  const _NavPicker();

  @override
  State<_NavPicker> createState() => _NavPickerState();
}

class _NavPickerState extends State<_NavPicker> {
  HikaNavTab _tab = HikaNavTab.home;
  int _cartCount = 3;
  bool _hasActiveOrder = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.sm,
      children: [
        _NoSafeArea(
          child: HikaBottomNav(
            currentTab: _tab,
            onTap: (tab) => setState(() => _tab = tab),
            cartCount: _cartCount,
            hasActiveOrder: _hasActiveOrder,
          ),
        ),
        HikaSegmented<int>(
          segments: const [
            HikaSegment(value: 0, label: 'فارغة'),
            HikaSegment(value: 3, label: '3'),
            HikaSegment(value: 120, label: '120'),
          ],
          selected: _cartCount,
          onChanged: (value) => setState(() => _cartCount = value),
        ),
        HikaSwitchRow(
          title: 'طلب جار',
          value: _hasActiveOrder,
          onChanged: (value) => setState(() => _hasActiveOrder = value),
        ),
      ],
    );
  }
}

/// Drops the phone's bottom inset, so a nav in the middle of the gallery is
/// 64 high.
class _NoSafeArea extends StatelessWidget {
  const _NoSafeArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: child,
    );
  }
}
