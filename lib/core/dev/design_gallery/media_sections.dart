import 'package:flutter/material.dart';

import '../../theme/hika_radii.dart';
import '../../theme/hika_spacing.dart';
import '../../widgets/hika_network_image.dart';
import 'gallery_section.dart';

/// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
/// category circle, item details 4:3. Needs the network: offline it shows
/// the failed frame.
class ImagesSection extends StatelessWidget {
  const ImagesSection({super.key});

  /// Public sample photo, gallery only (Wikimedia Commons).
  static const _sampleUrl =
      'https://upload.wikimedia.org/wikipedia/commons/a/a3/Eq_it-na_pizza-margherita_sep2005_sml.jpg';
  static const _name = 'بيتزا مارجريتا';

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Images',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          Wrap(
            spacing: HikaSpacing.md,
            runSpacing: HikaSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox.square(
                dimension: 156,
                child: HikaNetworkImage(
                  url: _sampleUrl,
                  name: _name,
                  inset: 10,
                ),
              ),
              SizedBox.square(
                dimension: 64,
                child: HikaNetworkImage(
                  url: _sampleUrl,
                  name: _name,
                  shape: HikaImageCircle(),
                  inset: 3,
                ),
              ),
            ],
          ),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: HikaNetworkImage(
              url: _sampleUrl,
              name: _name,
              shape: HikaImageRounded(HikaRadii.lg),
            ),
          ),
        ],
      ),
    );
  }
}
