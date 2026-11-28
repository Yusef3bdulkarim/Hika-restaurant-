import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_check_row.dart';
import '../../widgets/hika_choice_chip.dart';
import '../../widgets/hika_toggle_chip.dart';
import 'gallery_section.dart';

/// Choice chips: normal, selected, unavailable; with and without a caption.
/// Toggle chips: selected (with check) and not.
/// Labels are the design's Arabic examples.
class ChipsSection extends StatelessWidget {
  const ChipsSection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Chips',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChipRow([
            HikaChoiceChip(
              label: 'صغير',
              caption: '150 ج.م',
              selected: false,
              onTap: _noop,
            ),
            HikaChoiceChip(
              label: 'متوسط',
              caption: '200 ج.م',
              selected: true,
              onTap: _noop,
            ),
            HikaChoiceChip(
              label: 'كبير',
              caption: '250 ج.م',
              selected: false,
              onTap: _noop,
            ),
          ]),
          SizedBox(height: HikaSpacing.md),
          _ChipRow([
            HikaChoiceChip(
              label: 'صغير',
              caption: 'غير متاح',
              selected: false,
              onTap: null,
            ),
            HikaChoiceChip(
              label: '9:30 – 10:00 م',
              selected: true,
              onTap: _noop,
            ),
            HikaChoiceChip(
              label: '10:00 – 10:30 م',
              selected: false,
              onTap: _noop,
            ),
          ]),
          SizedBox(height: HikaSpacing.md),
          Wrap(
            spacing: HikaSpacing.sm,
            runSpacing: HikaSpacing.sm,
            children: [
              HikaToggleChip(label: 'الطعم', selected: true, onTap: _noop),
              HikaToggleChip(label: 'التغليف', selected: false, onTap: _noop),
              HikaToggleChip(label: 'المندوب', selected: true, onTap: _noop),
            ],
          ),
        ],
      ),
    );
  }
}

/// Equal columns with the design's 8 gap.
class _ChipRow extends StatelessWidget {
  const _ChipRow(this.chips);

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HikaSpacing.sm,
      children: [for (final chip in chips) Expanded(child: chip)],
    );
  }
}

/// Check rows: checked, unchecked, unavailable with a reason.
/// Texts are the design's add-on examples.
class ChecksSection extends StatelessWidget {
  const ChecksSection({super.key});

  static void _noop(bool _) {}

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Checks',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.sm,
        children: [
          HikaCheckRow(
            title: 'بطاطس بالجبن',
            trailing: '+45 ج.م',
            value: true,
            onChanged: _noop,
          ),
          HikaCheckRow(
            title: 'صوص رانش',
            trailing: '+30 ج.م',
            value: false,
            onChanged: _noop,
          ),
          HikaCheckRow(
            title: 'بطاطس استريبس بالجبن',
            trailing: '+60 ج.م',
            value: false,
            onChanged: null,
            unavailableReason: 'نفد اليوم',
          ),
        ],
      ),
    );
  }
}
