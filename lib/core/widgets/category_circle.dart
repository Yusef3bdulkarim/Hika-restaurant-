import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_network_image.dart';
import 'hika_pressable.dart';

/// A menu category (design `M1-Navigation`): the category photo in a 64
/// circle with its name under it, one line. The whole thing is one button
/// that screen readers hear as [name].
///
/// No photo: the circle is `surfaceMuted` with the name inside (from
/// [HikaNetworkImage]). A failed photo is not its own retry button here: a
/// tap anywhere opens the category.
class CategoryCircle extends StatelessWidget {
  const CategoryCircle({
    required this.name,
    required this.imageUrl,
    required this.onTap,
    @visibleForTesting this.cacheManager,
    super.key,
  });

  static const size = 64.0;

  final String name;

  /// Null when the category has no photo.
  final String? imageUrl;
  final VoidCallback onTap;

  /// Null = the package's default disk cache.
  final BaseCacheManager? cacheManager;

  @override
  Widget build(BuildContext context) {
    return HikaPressable(
      onTap: onTap,
      semanticLabel: name,
      builder: (context, _) => SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: HikaSpacing.inline,
          children: [
            SizedBox.square(
              dimension: size,
              // The block owns the tap, so the failed photo's retry stays off.
              child: IgnorePointer(
                child: HikaNetworkImage(
                  url: imageUrl,
                  name: name,
                  shape: const HikaImageCircle(),
                  inset: 3,
                  cacheManager: cacheManager,
                ),
              ),
            ),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.captionStrong.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
