import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../widgets/hika_check_row.dart';
import '../../widgets/hika_choice_chip.dart';
import '../../widgets/hika_icon.dart';
import '../../widgets/hika_radio_card.dart';
import '../../widgets/hika_segmented.dart';
import '../../widgets/hika_switch.dart';
import '../../widgets/hika_tabs.dart';
import '../../widgets/hika_toggle_chip.dart';
import '../../widgets/qty_stepper.dart';
import '../../widgets/star_rating.dart';
import 'gallery_section.dart';

/// Choice chips: normal, selected, unavailable; with and without a caption;
/// the time slots of the time sheet in a row of three.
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
          _ChipRow([
            HikaChoiceChip.slot(
              label: '10:00 – 10:30 م',
              selected: true,
              onTap: _noop,
            ),
            HikaChoiceChip.slot(
              label: '11:30 م – 12:00 ص',
              selected: false,
              onTap: _noop,
            ),
            HikaChoiceChip.slot(
              label: '12:00 – 12:30 ص',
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
/// Radio cards: payment methods, one selected.
/// Texts are the design's add-on and payment examples.
class ChecksSection extends StatelessWidget {
  const ChecksSection({super.key});

  static void _noop(bool _) {}
  static void _noopTap() {}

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
          SizedBox(height: HikaSpacing.sm),
          HikaRadioCard(
            title: 'كاش',
            subtitle: 'الدفع للمندوب عند الاستلام',
            icon: HikaIcons.cash,
            selected: true,
            onTap: _noopTap,
          ),
          HikaRadioCard(
            title: 'Vodafone Cash',
            subtitle: 'تحويل ثم رفع صورة الإيصال',
            icon: HikaIcons.mobileWallet,
            selected: false,
            onTap: _noopTap,
          ),
          HikaRadioCard(
            title: 'InstaPay',
            subtitle: 'تحويل ثم رفع صورة الإيصال',
            icon: HikaIcons.transfer,
            selected: false,
            onTap: _noopTap,
          ),
          HikaRadioCard(
            title: 'Vodafone Cash',
            subtitle: 'تحويل ثم رفع صورة الإيصال',
            icon: HikaIcons.mobileWallet,
            selected: false,
            onTap: null,
          ),
        ],
      ),
    );
  }
}

/// Qty steppers: compact at 2, compact at 1 (trash), large at 1 (minus off),
/// large with plus off (max reached).
class QuantitySection extends StatelessWidget {
  const QuantitySection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Quantity',
      child: Wrap(
        spacing: HikaSpacing.lg,
        runSpacing: HikaSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          QtyStepper.compact(
            quantity: 2,
            onIncrement: _noop,
            onDecrement: _noop,
          ),
          QtyStepper.compact(
            quantity: 1,
            onIncrement: _noop,
            onDecrement: _noop,
            onRemove: _noop,
          ),
          QtyStepper.large(quantity: 1, onIncrement: _noop, onDecrement: _noop),
          QtyStepper.large(quantity: 10, onIncrement: null, onDecrement: _noop),
        ],
      ),
    );
  }
}

/// Segmented: delivery / pickup with icons, and 3 text options.
/// Switch rows: balance (positive, subtitle changes), primary, disabled.
/// Tappable (local state) so the thumb slides can be checked by hand.
class SegmentedSection extends StatefulWidget {
  const SegmentedSection({super.key});

  @override
  State<SegmentedSection> createState() => _SegmentedSectionState();
}

class _SegmentedSectionState extends State<SegmentedSection> {
  var _method = 'delivery';
  var _period = 1;
  var _useBalance = true;
  var _usePartOfBalance = true;
  var _offers = true;

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Segmented and switch',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          HikaSegmented<String>(
            segments: const [
              HikaSegment(
                value: 'delivery',
                label: 'توصيل',
                icon: HikaIcons.delivery,
              ),
              HikaSegment(
                value: 'pickup',
                label: 'استلام من الفرع',
                icon: HikaIcons.branch,
              ),
            ],
            selected: _method,
            onChanged: (value) => setState(() => _method = value),
          ),
          HikaSegmented<int>(
            segments: const [
              HikaSegment(value: 0, label: 'اليوم'),
              HikaSegment(value: 1, label: 'الأسبوع'),
              HikaSegment(value: 2, label: 'الشهر'),
            ],
            selected: _period,
            onChanged: (value) => setState(() => _period = value),
          ),
          HikaSwitchRow(
            title: 'استخدام الرصيد',
            subtitle: _useBalance ? 'سيخصم 17 ج.م من الإجمالي' : 'رصيدك 17 ج.م',
            value: _useBalance,
            positive: true,
            onChanged: (value) => setState(() => _useBalance = value),
          ),
          HikaSwitchRow(
            title: 'استخدام الرصيد',
            subtitle: 'رصيدك 100 ج.م',
            detail: _usePartOfBalance ? 'سيخصم 60 ج.م ويتبقى 40 ج.م' : null,
            value: _usePartOfBalance,
            positive: true,
            onChanged: (value) => setState(() => _usePartOfBalance = value),
          ),
          HikaSwitchRow(
            title: 'إشعارات العروض',
            value: _offers,
            onChanged: (value) => setState(() => _offers = value),
          ),
          const HikaSwitchRow(
            title: 'استخدام الرصيد',
            subtitle: 'يستخدم الرصيد بدءا من 15 ج.م ورصيدك 12 ج.م',
            value: false,
            onChanged: null,
          ),
          const HikaSwitchRow(
            title: 'استخدام الرصيد',
            subtitle: 'رصيدك 12 ج.م',
            detail: 'يستخدم الرصيد بدءا من 15 ج.م',
            value: false,
            positive: true,
            onChanged: null,
          ),
        ],
      ),
    );
  }
}

/// Star rating: tappable (local state, starts at 4 like the design) and
/// read-only.
class RatingSection extends StatefulWidget {
  const RatingSection({super.key});

  @override
  State<RatingSection> createState() => _RatingSectionState();
}

class _RatingSectionState extends State<RatingSection> {
  var _rating = 4;

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Rating',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          StarRating(
            value: _rating,
            onChanged: (value) => setState(() => _rating = value),
          ),
          const StarRating(value: 2, onChanged: null),
        ],
      ),
    );
  }
}

/// Tabs: menu (scrollable, the design's sections) and page (2 equal tabs,
/// the first with a count; then the day tabs with a date under each).
/// Each uses its own `DefaultTabController`.
class TabsSection extends StatelessWidget {
  const TabsSection({super.key});

  static const _menu = [
    'الوجبات',
    'بيتزا',
    'فطير',
    'فطير حلو',
    'صاروخ',
    'كريب',
    'باستا',
    'حواوشي',
    'مشروبات',
    'إضافات',
  ];

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Tabs',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          DefaultTabController(
            length: _menu.length,
            initialIndex: 1,
            child: const HikaTabs.menu(labels: _menu),
          ),
          const DefaultTabController(
            length: 2,
            child: HikaTabs.page(
              labels: ['الحالية', 'السابقة'],
              counts: [1, null],
            ),
          ),
          const DefaultTabController(
            length: 2,
            child: HikaTabs.page(
              labels: ['اليوم', 'غدا'],
              sublabels: ['الخميس 22 أكتوبر', 'الجمعة 23 أكتوبر'],
            ),
          ),
        ],
      ),
    );
  }
}
