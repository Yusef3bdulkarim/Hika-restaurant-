import 'package:flutter/material.dart';

import '../../theme/hika_spacing.dart';
import '../../theme/theme_context.dart';
import '../../widgets/hika_button.dart';
import '../../widgets/hika_icon.dart';
import '../../widgets/hika_icon_button.dart';
import 'gallery_section.dart';

/// Every button variant and size: enabled (tap to see pressed) and disabled with a reason.
/// Labels are the design's Arabic examples.
class ButtonsSection extends StatelessWidget {
  const ButtonsSection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: HikaSpacing.md);
    return const GallerySection(
      title: 'Buttons',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HikaButton.primary(
            label: 'تأكيد الطلب',
            size: HikaButtonSize.large,
            onPressed: _noop,
          ),
          gap,
          HikaButton.primary(
            label: 'تأكيد الطلب',
            size: HikaButtonSize.large,
            onPressed: null,
            disabledReason: 'لم يتم اختيار المنطقة',
          ),
          gap,
          HikaButton.primary(
            label: 'تأكيد الطلب',
            size: HikaButtonSize.large,
            onPressed: _noop,
            isLoading: true,
          ),
          gap,
          HikaButton.primary(
            label: 'تأكيد الطلب',
            size: HikaButtonSize.large,
            onPressed: _noop,
            price: '413 ج.م',
            isLoading: true,
            loadingLabel: 'جار إرسال الطلب',
          ),
          gap,
          HikaButton.primary(
            label: 'إضافة إلى السلة',
            size: HikaButtonSize.large,
            onPressed: _noop,
            price: '220 ج.م',
          ),
          gap,
          HikaButton.primary(
            label: 'إتمام الطلب',
            size: HikaButtonSize.large,
            onPressed: _noop,
            priceLoading: true,
          ),
          gap,
          HikaButton.primary(label: 'إنشاء حساب', onPressed: _noop),
          gap,
          HikaButton.secondary(
            label: 'إعادة المحاولة',
            onPressed: _noop,
            isLoading: true,
          ),
          gap,
          HikaButton.secondary(
            label: 'إضافة عنوان آخر',
            size: HikaButtonSize.large,
            onPressed: _noop,
          ),
          gap,
          HikaButton.secondary(
            label: 'إعادة المحاولة',
            onPressed: null,
            disabledReason: 'لا يوجد اتصال بالإنترنت بعد',
          ),
          gap,
          HikaButton.secondary(
            label: 'الاتصال بالمطعم',
            size: HikaButtonSize.large,
            icon: HikaIcons.phone,
            onPressed: _noop,
          ),
          gap,
          HikaButton.text(label: 'تغيير العنوان', onPressed: _noop),
          HikaButton.text(label: 'تغيير العنوان', onPressed: null),
          HikaButton.text(
            label: 'تغيير العنوان',
            onPressed: _noop,
            isLoading: true,
          ),
          gap,
          HikaButton.danger(
            label: 'إلغاء الطلب',
            icon: HikaIcons.trash,
            onPressed: _noop,
          ),
          HikaButton.danger(
            label: 'إلغاء الطلب',
            onPressed: null,
            disabledReason: 'بدأ تحضير الطلب',
          ),
          gap,
          HikaButton.dangerTonal(
            label: 'تسجيل الخروج',
            size: HikaButtonSize.large,
            onPressed: _noop,
          ),
          gap,
          HikaButton.dangerTonal(label: 'حذف العنوان', onPressed: null),
          gap,
          _InverseButtons(),
          gap,
          Wrap(
            children: [
              HikaIconButton.neutral(
                icon: HikaIcons.back,
                semanticLabel: 'رجوع',
                onPressed: _noop,
              ),
              HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: 'إضافة إلى السلة',
                onPressed: _noop,
              ),
              HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: 'إضافة إلى السلة',
                onPressed: _noop,
                isLoading: true,
              ),
              HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: 'إضافة إلى السلة الصنف نفد',
                onPressed: null,
              ),
              HikaIconButton.bare(
                icon: HikaIcons.back,
                semanticLabel: 'رجوع',
                onPressed: _noop,
              ),
              HikaIconButton.bare(
                icon: HikaIcons.close,
                semanticLabel: 'إغلاق',
                onPressed: null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// [HikaButton.inverse] lives on a `primary` page, so it is shown on one.
class _InverseButtons extends StatelessWidget {
  const _InverseButtons();

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: HikaSpacing.md);
    return ColoredBox(
      color: context.colors.primary,
      child: const Padding(
        padding: EdgeInsets.all(HikaSpacing.lg),
        child: Column(
          children: [
            HikaButton.inverse(
              label: 'يلا نطلب',
              size: HikaButtonSize.large,
              onPressed: _noop,
            ),
            gap,
            HikaButton.inverse(label: 'يلا نطلب', onPressed: null),
            gap,
            HikaButton.inverse(
              label: 'يلا نطلب',
              size: HikaButtonSize.large,
              onPressed: _noop,
              isLoading: true,
            ),
          ],
        ),
      ),
    );
  }
}
