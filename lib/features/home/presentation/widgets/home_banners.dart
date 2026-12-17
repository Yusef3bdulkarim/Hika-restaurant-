import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../domain/entities/home_content.dart';
import 'home_banner_card.dart';

/// The part of the next card that shows: 320 cards on a 375 screen.
const _peek = 27.0;

/// From the start of a card to the start of the next, in a row this wide.
double _stepIn(double rowWidth) => rowWidth - HikaSpacing.screenMargin - _peek;

/// The hero row of Home (design `M3-08`): the banners side by side with the
/// edge of the next one visible, moved by hand only, one card at a time, and
/// the dots under them. One banner fills the width and has no dots.
///
/// Not a `PageView`: that needs a fixed height, and here the row is as high as
/// its tallest card. [banners] is not empty.
class HomeBanners extends StatefulWidget {
  const HomeBanners({
    required this.banners,
    required this.onOpen,
    @visibleForTesting this.cacheManager,
    super.key,
  });

  final List<ShownBanner> banners;
  final ValueChanged<ShownBanner> onOpen;

  /// Null = the package's default disk cache.
  final BaseCacheManager? cacheManager;

  @override
  State<HomeBanners> createState() => _HomeBannersState();
}

class _HomeBannersState extends State<HomeBanners> {
  static const _gap = HikaSpacing.md;

  /// Off the spacing scale, from the design.
  static const _dotsGap = 10.0;

  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final banners = widget.banners;
    final count = banners.length;

    Widget card(int i, {required String semanticName}) => HomeBannerCard(
      key: ValueKey(banners[i].id),
      banner: banners[i],
      semanticName: semanticName,
      onTap: () => widget.onOpen(banners[i]),
      cacheManager: widget.cacheManager,
    );

    if (count == 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        child: card(0, semanticName: banners.single.title),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final step = _stepIn(box.maxWidth);
        final width = step - _gap;
        return Column(
          spacing: _dotsGap,
          children: [
            SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              physics: const _SnapPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: HikaSpacing.screenMargin,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (var i = 0; i < count; i++)
                      SizedBox(
                        width: width,
                        child: card(
                          i,
                          semanticName: l10n.homeBannerPosition(
                            banners[i].title,
                            i + 1,
                            count,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _Dots(
                count: count,
                index: _controller.hasClients
                    ? (_controller.offset / step).round().clamp(0, count - 1)
                    : 0,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Stops on a card: the nearest one, or the next one in the direction of a
/// fling. The last card stops at the end of the row.
///
/// The step is worked out from the row at each swipe, not passed in: a scroll
/// view keeps its first physics when only the values in it change, so a step
/// from before the screen was turned would stay.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({super.parent});

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Past an end, or pushed against it: the platform's own behavior.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final step = _stepIn(position.viewportDimension);
    final tolerance = toleranceFor(position);
    final lean = velocity.abs() < tolerance.velocity ? 0 : velocity.sign / 2;
    final card = (position.pixels / step + lean).round();
    final target = math.min(card * step, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// One dot per banner, the current one wide and red. Screen readers hear the
/// place in the label of each banner.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  // Off the spacing scale, from the design.
  static const _size = 6.0;
  static const _currentWidth = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: HikaSpacing.inline,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : HikaMotion.base,
            width: i == index ? _currentWidth : _size,
            height: _size,
            decoration: BoxDecoration(
              color: i == index ? c.primary : c.borderStrong,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
          ),
      ],
    );
  }
}
