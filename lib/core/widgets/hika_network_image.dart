import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_colors.dart';
import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';
import 'skeleton.dart';

/// The outline of a [HikaNetworkImage].
sealed class HikaImageShape {
  const HikaImageShape();
}

/// A rounded box: card 1:1 (`md`), item details 4:3 (`lg`), cart.
final class HikaImageRounded extends HikaImageShape {
  const HikaImageRounded([this.radius = HikaRadii.md]);

  final double radius;
}

/// A circle: category (64).
final class HikaImageCircle extends HikaImageShape {
  const HikaImageCircle();
}

/// A menu photo from the network (design `M1-Images`), cached on disk.
///
/// Fills the box its parent gives (the card sets the size). Photos have a
/// white bg, so a loaded photo always sits on a `surface` box with a
/// `border`, [inset] from its edge, `contain`, clipped to [shape].
/// While loading: a shining skeleton in the same shape, then the photo fades
/// in over `base` (at once with reduced motion). Screen readers hear [name].
///
/// No photo ([url] null): a `surfaceMuted` shape with the oven icon and
/// [name] (name only in a circle). Failed: the white box with the image-off
/// icon, plus text and retry when big; tapping it loads the photo again.
/// Big = the box's short side is 120 or more (card 156), else small (96).
///
/// [HikaNetworkImage.cover] is the edge to edge look of Home (design `M3-08`).
class HikaNetworkImage extends StatefulWidget {
  const HikaNetworkImage({
    required this.url,
    required this.name,
    this.shape = const HikaImageRounded(),
    this.inset = 0,
    this.cacheManager,
    super.key,
  }) : alignment = Alignment.center,
       _fullBleed = false;

  /// The photo fills the whole shape (`cover`), with no white box, border or
  /// inset: for photos that bring their own background. [alignment] is the
  /// part kept when the box is not as wide as the photo.
  const HikaNetworkImage.cover({
    required this.url,
    required this.name,
    this.shape = const HikaImageRounded(),
    this.alignment = Alignment.center,
    this.cacheManager,
    super.key,
  }) : inset = 0,
       _fullBleed = true;

  /// Null when the item has no photo.
  final String? url;

  /// The item name: the photo's spoken label.
  final String name;
  final HikaImageShape shape;

  /// Space between the box edge and the photo (card 10, category 3).
  final double inset;

  /// Used by [HikaNetworkImage.cover] only.
  final AlignmentGeometry alignment;
  final bool _fullBleed;

  /// Null = the package's default disk cache. Tests pass a fake; widgets
  /// built on this one (`CategoryCircle`) pass theirs through.
  final BaseCacheManager? cacheManager;

  @override
  State<HikaNetworkImage> createState() => _HikaNetworkImageState();
}

class _HikaNetworkImageState extends State<HikaNetworkImage> {
  static const _bigMinSide = 120.0;

  /// Under this side a rounded box has no room for the name (the 64 photo of a
  /// cart line).
  static const _iconOnlyMaxSide = 80.0;

  /// Bumped on retry: a new key gives the photo a fresh load.
  int _attempt = 0;

  Future<void> _retry(String url) async {
    // Also drops a broken file from the disk cache, not only the failed load.
    await CachedNetworkImage.evictFromCache(
      url,
      cacheManager: widget.cacheManager,
    );
    if (mounted) setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : HikaMotion.base;

    return SizedBox.expand(
      child: url == null
          ? _noPhoto(context)
          : CachedNetworkImage(
              key: ValueKey(_attempt),
              imageUrl: url,
              cacheManager: widget.cacheManager,
              fadeInDuration: fade,
              fadeOutDuration: fade,
              placeholder: (context, _) => _skeleton(),
              imageBuilder: (context, image) => _framed(
                context,
                Image(
                  image: image,
                  fit: widget._fullBleed ? BoxFit.cover : BoxFit.contain,
                  alignment: widget.alignment,
                  semanticLabel: widget.name,
                ),
              ),
              errorWidget: (context, _, _) => _failed(context, url),
            ),
    );
  }

  ShapeBorder _outline({BorderSide side = BorderSide.none}) =>
      switch (widget.shape) {
        HikaImageRounded(:final radius) => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side,
        ),
        HikaImageCircle() => CircleBorder(side: side),
      };

  bool _isBig(BoxConstraints box) => box.biggest.shortestSide >= _bigMinSide;

  Widget _skeleton() => HikaShimmer(
    child: LayoutBuilder(
      builder: (context, box) => switch (widget.shape) {
        HikaImageRounded(:final radius) => SkeletonBox(
          width: box.maxWidth,
          height: box.maxHeight,
          radius: radius,
        ),
        HikaImageCircle() => Center(
          child: SkeletonBox.circle(size: box.biggest.shortestSide),
        ),
      },
    ),
  );

  /// The white box with its border. The cover look has none.
  ShapeDecoration _whiteBox(HikaColors c) => ShapeDecoration(
    color: c.surface,
    shape: _outline(side: BorderSide(color: c.border)),
  );

  /// [photo] clipped to the shape, inside the white box unless full bleed.
  Widget _framed(BuildContext context, Widget photo) {
    final clipped = ClipPath(
      clipper: ShapeBorderClipper(shape: _outline()),
      child: Padding(
        padding: EdgeInsets.all(widget.inset),
        child: SizedBox.expand(child: photo),
      ),
    );
    if (widget._fullBleed) return clipped;
    return DecoratedBox(decoration: _whiteBox(context.colors), child: clipped);
  }

  /// The item has no photo: muted shape, oven icon and the name.
  Widget _noPhoto(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    Widget name(TextStyle style) =>
        _line(widget.name, style.copyWith(color: c.textSecondary));
    Widget oven(double size) =>
        HikaIcon(HikaIcons.oven, size: size, color: c.textSecondary);

    return DecoratedBox(
      decoration: ShapeDecoration(color: c.surfaceMuted, shape: _outline()),
      child: LayoutBuilder(
        builder: (context, box) => switch (widget.shape) {
          HikaImageCircle() => _centered(gap: 0, [name(t.micro)]),
          HikaImageRounded() when _isBig(box) => _centered(
            gap: HikaSpacing.inline,
            [oven(22), name(t.caption)],
          ),
          HikaImageRounded() when box.biggest.shortestSide < _iconOnlyMaxSide =>
            Center(child: oven(18)),
          HikaImageRounded() => _centered(gap: HikaSpacing.xs, [
            oven(18),
            name(t.micro),
          ]),
        },
      ),
    );
  }

  /// The photo failed: white box (muted when full bleed), image-off icon, tap
  /// to load it again.
  Widget _failed(BuildContext context, String url) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    Widget icon(double size) =>
        HikaIcon(HikaIcons.imageOff, size: size, color: c.textSecondary);

    return HikaPressable(
      onTap: () => _retry(url),
      semanticLabel: l10n.imageFailedLabel(widget.name),
      builder: (context, _) => DecoratedBox(
        decoration: widget._fullBleed
            ? ShapeDecoration(color: c.surfaceMuted, shape: _outline())
            : _whiteBox(c),
        child: LayoutBuilder(
          builder: (context, box) => switch (widget.shape) {
            _ when _isBig(box) => _centered(gap: HikaSpacing.inline, [
              icon(24),
              _line(
                l10n.imageFailed,
                t.caption.copyWith(color: c.textSecondary),
              ),
              _line(
                l10n.imageRetry,
                t.captionSemibold.copyWith(color: c.primaryDeep),
              ),
            ]),
            HikaImageCircle() => Center(child: icon(20)),
            HikaImageRounded() => Center(child: icon(22)),
          },
        ),
      ),
    );
  }

  Widget _centered(List<Widget> children, {required double gap}) => Padding(
    padding: const EdgeInsets.all(HikaSpacing.sm),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: gap,
        children: children,
      ),
    ),
  );

  /// Centered text, 2 lines at most; [Flexible] so a tight box ends it with
  /// an ellipsis instead of overflowing.
  Widget _line(String text, TextStyle style) => Flexible(
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: style,
    ),
  );
}
