import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../theme/hika_motion.dart';
import '../theme/hika_radii.dart';
import '../theme/theme_context.dart';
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
class HikaNetworkImage extends StatelessWidget {
  const HikaNetworkImage({
    required this.url,
    required this.name,
    this.shape = const HikaImageRounded(),
    this.inset = 0,
    @visibleForTesting this.cacheManager,
    super.key,
  });

  /// Null when the item has no photo.
  final String? url;

  /// The item name: the photo's spoken label.
  final String name;
  final HikaImageShape shape;

  /// Space between the box edge and the photo (card 10, category 3).
  final double inset;

  /// Null = the package's default disk cache.
  final BaseCacheManager? cacheManager;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final url = this.url;
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : HikaMotion.base;

    return SizedBox.expand(
      child: url == null
          // No photo: the muted shape (icon and name come with the empty
          // state, task 07-07).
          ? DecoratedBox(
              decoration: ShapeDecoration(
                color: c.surfaceMuted,
                shape: _outline(),
              ),
            )
          : CachedNetworkImage(
              imageUrl: url,
              cacheManager: cacheManager,
              fadeInDuration: fade,
              fadeOutDuration: fade,
              placeholder: (context, _) => _skeleton(),
              imageBuilder: (context, image) => _framed(
                context,
                Image(image: image, fit: BoxFit.contain, semanticLabel: name),
              ),
              // A failed photo keeps the frame (icon, text and retry come
              // with the failed state, task 07-07).
              errorWidget: (context, _, _) => _framed(context, null),
            ),
    );
  }

  ShapeBorder _outline({BorderSide side = BorderSide.none}) => switch (shape) {
    HikaImageRounded(:final radius) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    ),
    HikaImageCircle() => CircleBorder(side: side),
  };

  Widget _skeleton() => HikaShimmer(
    child: LayoutBuilder(
      builder: (context, box) => switch (shape) {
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

  /// The white box with its border, and [photo] clipped to the shape inside.
  Widget _framed(BuildContext context, Widget? photo) {
    final c = context.colors;
    final outline = _outline(side: BorderSide(color: c.border));
    return DecoratedBox(
      decoration: ShapeDecoration(color: c.surface, shape: outline),
      child: photo == null
          ? null
          : ClipPath(
              clipper: ShapeBorderClipper(shape: _outline()),
              child: Padding(
                padding: EdgeInsets.all(inset),
                child: SizedBox.expand(child: photo),
              ),
            ),
    );
  }
}
