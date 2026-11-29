import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_badge.dart';
import 'gallery_section.dart';

/// Badges: the 4 tones with the design's examples, and count badges.
class BadgesSection extends StatelessWidget {
  const BadgesSection({super.key});

  static final _nbsp = String.fromCharCode(0xA0);

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Badges',
      child: Wrap(
        spacing: HikaSpacing.sm,
        runSpacing: HikaSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          HikaBadge(label: 'توفير 20$_nbspج.م', tone: HikaBadgeTone.positive),
          const HikaBadge(label: 'الأكثر طلباً', tone: HikaBadgeTone.brand),
          const HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral),
          const HikaBadge(label: 'نفد اليوم', tone: HikaBadgeTone.inverse),
          const HikaCountBadge(count: 1),
          const HikaCountBadge(count: 12),
        ],
      ),
    );
  }
}
