import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/item_badge_labels.dart';
import '../../domain/entities/home_content.dart';

/// One Home banner (design `M3-08`, shorter as decided in v1.2): the photo in
/// the end half with the badge on its top corner, and the title, the big price
/// and the red button in the start half. Fills the
/// width its parent gives and is at least [minHeight] high, more when its text
/// needs it.
///
/// The whole card is one button, read out as [semanticName], the badge and the
/// prices. Only a photo that failed keeps its own tap, to load it again.
class HomeBannerCard extends StatelessWidget {
  const HomeBannerCard({
    required this.banner,
    required this.semanticName,
    required this.onTap,
    this.cacheManager,
    super.key,
  });

  final ShownBanner banner;

  /// The title, with the place in the row when there are more banners.
  final String semanticName;
  final VoidCallback onTap;

  /// Null = the package's default disk cache. Tests pass a fake one.
  final BaseCacheManager? cacheManager;

  static const minHeight = 160.0;

  /// The text half.
  static const _textWidth = 0.5;

  /// The photo starts a little inside the text half, and the fade over that
  /// part hides its edge. The photos keep an empty margin of 7 % or more
  /// around the food, so the food starts where the fade ends.
  static const _photoWidth = 0.55;

  static const _textPadding = EdgeInsetsDirectional.fromSTEB(
    HikaSpacing.lg,
    HikaSpacing.md,
    HikaSpacing.xs,
    HikaSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final badge = banner.badge;
    final price = banner.price;
    final oldPrice = price?.oldPrice;

    return HikaPressable(
      onTap: onTap,
      semanticLabel: [
        semanticName,
        if (badge != null) itemBadgeLabel(l10n, badge),
        if (price != null)
          price.startsFrom
              ? l10n.menuStartsFrom(l10n.money(price.price))
              : l10n.money(price.price),
        if (oldPrice != null) l10n.menuOldPriceLabel(l10n.money(oldPrice)),
      ].join('\n'),
      builder: (context, pressed) => ClipRRect(
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        child: ColoredBox(
          color: c.surfaceMuted,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: minHeight,
            ),
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerEnd,
                    widthFactor: _photoWidth,
                    child: HikaNetworkImage.cover(
                      url: banner.imageUrl,
                      name: banner.title,
                      shape: const HikaImageRounded(0),
                      // Keeps the photo's empty margin under the fade.
                      alignment: AlignmentDirectional.centerStart,
                      cacheManager: cacheManager,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [
                            c.surfaceMuted,
                            c.surfaceMuted.withValues(alpha: 0),
                          ],
                          stops: const [1 - _photoWidth, _textWidth],
                        ),
                      ),
                    ),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: _textWidth,
                  child: Padding(
                    padding: _textPadding,
                    child: _Details(banner: banner, pressed: pressed),
                  ),
                ),
                // On the photo, so the text half stays short.
                if (badge != null)
                  PositionedDirectional(
                    top: HikaSpacing.md,
                    end: HikaSpacing.md,
                    child: HikaBadge(
                      label: itemBadgeLabel(l10n, badge),
                      tone: itemBadgeTone(badge),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.banner, required this.pressed});

  final ShownBanner banner;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final price = banner.price;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: HikaSpacing.inline,
      children: [
        Text(
          banner.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t.h2.copyWith(color: c.textPrimary),
        ),
        if (price != null) _Price(price: price),
        _OrderPill(pressed: pressed),
      ],
    );
  }
}

/// The price as the biggest thing on the card, the old one struck after it
/// on the same line ([_PriceLine]). «يبدأ من» goes above them: the text half
/// has no room for the three.
class _Price extends StatelessWidget {
  const _Price({required this.price});

  final PriceTag price;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final oldPrice = price.oldPrice;

    // A long amount shrinks instead of breaking.
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        l10n.money(price.price),
        maxLines: 1,
        style: t.h1.copyWith(color: c.positiveDeep),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (price.startsFrom)
          Text(
            l10n.homeBannerStartsFrom,
            style: t.captionSemibold.copyWith(color: c.textSecondary),
          ),
        if (oldPrice == null)
          amount
        else
          _PriceLine(
            price: amount,
            old: Text(
              l10n.money(oldPrice),
              maxLines: 1,
              style: t.bodySmall.copyWith(
                color: c.textSecondary,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ),
      ],
    );
  }
}

/// [price] then [old] on one line, bottoms lined up, when the price keeps at
/// least [_minScale] of its width there (it shrinks to fit); [old] under it
/// otherwise, as with a large font.
///
/// Not a `LayoutBuilder`: the banner row asks its cards for their intrinsic
/// height, and a `LayoutBuilder` cannot give one.
class _PriceLine extends MultiChildRenderObjectWidget {
  _PriceLine({required Widget price, required Widget old})
    : super(children: [price, old]);

  @override
  _RenderPriceLine createRenderObject(BuildContext context) =>
      _RenderPriceLine(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderPriceLine renderObject) {
    renderObject.textDirection = Directionality.of(context);
  }
}

class _PriceLineParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderPriceLine extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PriceLineParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PriceLineParentData> {
  _RenderPriceLine(this._textDirection);

  static const _minScale = 0.8;
  static const _gap = HikaSpacing.inline;

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _price => firstChild!;
  RenderBox get _old => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PriceLineParentData) {
      child.parentData = _PriceLineParentData();
    }
  }

  bool _oneLine(double width) =>
      width - _old.getMaxIntrinsicWidth(double.infinity) - _gap >=
      _price.getMaxIntrinsicWidth(double.infinity) * _minScale;

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _price.getMinIntrinsicWidth(height),
    _old.getMinIntrinsicWidth(height),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _price.getMaxIntrinsicWidth(height) +
      _gap +
      _old.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  double _heightFor(double width) {
    final old = _old.getMaxIntrinsicHeight(width);
    final price = _price.getMaxIntrinsicHeight(width);
    return _oneLine(width) ? math.max(price, old) : price + old;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).size;

  @override
  void performLayout() {
    final placed = _place(constraints, ChildLayoutHelper.layoutChild);
    size = constraints.constrain(placed.size);
    (_price.parentData! as _PriceLineParentData).offset = placed.price;
    (_old.parentData! as _PriceLineParentData).offset = placed.old;
  }

  /// Lays the two children out with [layoutChild] and says where they go.
  ({Size size, Offset price, Offset old}) _place(
    BoxConstraints constraints,
    ChildLayouter layoutChild,
  ) {
    final width = constraints.maxWidth;
    final rtl = _textDirection == TextDirection.rtl;
    if (_oneLine(width)) {
      final old = layoutChild(_old, BoxConstraints(maxWidth: width));
      final price = layoutChild(
        _price,
        BoxConstraints(maxWidth: width - old.width - _gap),
      );
      final line = Size(
        price.width + _gap + old.width,
        math.max(price.height, old.height),
      );
      return (
        size: line,
        price: Offset(
          rtl ? line.width - price.width : 0,
          line.height - price.height,
        ),
        old: Offset(rtl ? 0 : price.width + _gap, line.height - old.height),
      );
    }
    final price = layoutChild(_price, BoxConstraints(maxWidth: width));
    final old = layoutChild(_old, BoxConstraints(maxWidth: width));
    final column = Size(
      math.max(price.width, old.width),
      price.height + old.height,
    );
    return (
      size: column,
      price: Offset(rtl ? column.width - price.width : 0, 0),
      old: Offset(rtl ? column.width - old.width : 0, price.height),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// «اطلب الآن». Only the look of a button: the card takes the tap.
class _OrderPill extends StatelessWidget {
  const _OrderPill({required this.pressed});

  final bool pressed;

  // Off the spacing scale, from the design.
  static const _minHeight = 42.0;
  static const _sidePadding = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: _sidePadding,
        vertical: HikaSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: pressed ? c.primaryPressed : c.primary,
        borderRadius: BorderRadius.circular(HikaRadii.full),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          AppLocalizations.of(context).homeBannerOrder,
          textAlign: TextAlign.center,
          style: context.textStyles.bodySemibold.copyWith(color: c.onPrimary),
        ),
      ),
    );
  }
}
