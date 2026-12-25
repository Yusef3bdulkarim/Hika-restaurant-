import 'package:flutter/material.dart';

import '../../theme/hika_radii.dart';
import '../../theme/hika_spacing.dart';
import '../../widgets/category_circle.dart';
import '../../widgets/hika_button.dart';
import '../../widgets/hika_network_image.dart';
import '../../widgets/hika_stamp.dart';
import 'gallery_section.dart';

/// Network images in the 3 shapes the app uses (`M1-Images`): card 1:1,
/// category circle, item details 4:3, then the no-photo and failed states
/// and the category row.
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
          _CategoryRow(sampleUrl: _sampleUrl),
        ],
      ),
    );
  }
}

/// The home category row: scrolls sideways, gap 12, one without a photo.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.sampleUrl});

  final String sampleUrl;

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.md,
        children: [
          for (final name in ['بيتزا', 'فطير', 'صاروخ', 'فطير حلو'])
            CategoryCircle(name: name, imageUrl: sampleUrl, onTap: _noop),
          const CategoryCircle(name: 'كريب', imageUrl: null, onTap: _noop),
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

/// The stamp faces (`M1-Stamp`, and the 120 one of `M5-19-Confirm`, red and
/// in the blue of `M5-19-Transfer`), stamped once on open; replay plays the
/// moment again (new keys = new stamps).
class StampSection extends StatefulWidget {
  const StampSection({super.key});

  @override
  State<StampSection> createState() => _StampSectionState();
}

class _StampSectionState extends State<StampSection> {
  int _play = 0;

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Stamp',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HikaSpacing.lg,
        children: [
          Wrap(
            spacing: HikaSpacing.lg,
            runSpacing: HikaSpacing.lg,
            children: [
              HikaStamp.order(number: 1042, key: ValueKey(('order', _play))),
              HikaStamp.delivered(
                amount: 17,
                key: ValueKey(('delivered', _play)),
              ),
              HikaStamp.placed(number: 1024, key: ValueKey(('placed', _play))),
              HikaStamp.placed(
                number: 1024,
                waiting: true,
                key: ValueKey(('waiting', _play)),
              ),
            ],
          ),
          HikaButton.secondary(
            label: 'إعادة الختم',
            onPressed: () => setState(() => _play++),
          ),
        ],
      ),
    );
  }
}
