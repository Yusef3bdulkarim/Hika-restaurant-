import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_network_image.dart';

/// The cream stage at the top of the item and meal pages (designs `M4-12`,
/// `M4-13`): the photo, drawn under the status bar. The sheet of the page
/// overlaps its bottom by [sheetOverlap].
class ItemStageHero extends StatelessWidget {
  const ItemStageHero({required this.name, required this.imageUrl, super.key});

  /// The item or meal name, used by the photo placeholder.
  final String name;

  /// The photo, if any.
  final String? imageUrl;

  /// Off the spacing scale, from the design.
  static const height = 384.0;
  static const sheetOverlap = 28.0;
  static const _photoSize = 260.0;
  static const _photoTop = 62.0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surfaceMuted,
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: _photoTop,
              width: _photoSize,
              height: _photoSize,
              child: HikaNetworkImage(
                url: imageUrl,
                name: name,
                shape: const HikaImageRounded(HikaRadii.lg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
