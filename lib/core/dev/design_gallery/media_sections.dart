import 'package:flutter/material.dart';

import '../../theme/hika_radii.dart';
import '../../theme/hika_spacing.dart';
import '../../widgets/hika_network_image.dart';
import 'gallery_section.dart';

/// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
/// category circle, item details 4:3, then the no-photo and failed states.
/// Needs the network: offline the photos show the failed state.
class ImagesSection extends StatelessWidget {
  const ImagesSection({super.key});

  /// Public sample photo, gallery only (Wikimedia Commons).
  static const _sampleUrl =
      'https://upload.wikimedia.org/wikipedia/commons/a/a3/Eq_it-na_pizza-margherita_sep2005_sml.jpg';
  static const _name = 'بيتزا مارجريتا';

  /// A missing file on the same host: always the failed state.
  static const _brokenUrl =
      'https://upload.wikimedia.org/wikipedia/commons/0/00/hika_missing.png';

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
          _StateRow(url: null),
          _StateRow(url: _brokenUrl),
        ],
      ),
    );
  }
}

/// One state in the 3 sizes of `M1-Images`: card 156, small 96, circle 64.
/// [url] null = no photo, a broken url = failed (tap to retry).
class _StateRow extends StatelessWidget {
  const _StateRow({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: HikaSpacing.md,
      runSpacing: HikaSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox.square(
          dimension: 156,
          child: HikaNetworkImage(url: url, name: 'كريب بانيه', inset: 10),
        ),
        SizedBox.square(
          dimension: 96,
          child: HikaNetworkImage(url: url, name: 'باستا فراخ', inset: 6),
        ),
        SizedBox.square(
          dimension: 64,
          child: HikaNetworkImage(
            url: url,
            name: 'مشروبات',
            shape: const HikaImageCircle(),
            inset: 3,
          ),
        ),
      ],
    );
  }
}
