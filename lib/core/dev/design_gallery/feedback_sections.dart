import 'package:flutter/material.dart';

import '../../presentation/view_status.dart';
import '../../theme/hika_radii.dart';
import '../../theme/hika_spacing.dart';
import '../../theme/theme_context.dart';
import '../../widgets/hika_badge.dart';
import '../../widgets/hika_bottom_sheet.dart';
import '../../widgets/hika_button.dart';
import '../../widgets/hika_choice_chip.dart';
import '../../widgets/hika_dialog.dart';
import '../../widgets/hika_icon.dart';
import '../../widgets/hika_illustration.dart';
import '../../widgets/hika_refresh.dart';
import '../../widgets/hika_snackbar.dart';
import '../../widgets/hika_status_view.dart';
import '../../widgets/inline_alert.dart';
import '../../widgets/inline_error_block.dart';
import '../../widgets/offline_bar.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/state_views.dart';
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
          const HikaBadge(label: 'الأكثر طلبا', tone: HikaBadgeTone.brand),
          const HikaBadge(label: 'جديد', tone: HikaBadgeTone.info),
          const HikaBadge(label: 'نفد اليوم', tone: HikaBadgeTone.inverse),
          const HikaBadge(label: 'مطلوب', tone: HikaBadgeTone.error),
          const HikaCountBadge(count: 1),
          const HikaCountBadge(count: 12),
        ],
      ),
    );
  }
}

/// Inline alerts: the 5 tones with the design's examples, a title-only alert,
/// actions, and the "closed" alert with the moon icon.
class AlertsSection extends StatelessWidget {
  const AlertsSection({super.key});

  static final _nbsp = String.fromCharCode(0xA0);

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Alerts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          const InlineAlert(
            tone: InlineAlertTone.success,
            title: 'تم قبول الإيصال',
            message: 'جار تحضير طلبك',
          ),
          const InlineAlert(
            tone: InlineAlertTone.info,
            title: 'الدفع قيد المراجعة',
            message: 'نراجع الدفع خلال 10 دقائق عادة',
          ),
          InlineAlert(
            tone: InlineAlertTone.warning,
            title: 'تنتهي صلاحية 5$_nbspج.م يوم 25 أكتوبر',
            actionLabel: 'تصفح القائمة',
            onAction: _noop,
          ),
          const InlineAlert(
            tone: InlineAlertTone.error,
            title: 'تعذر تحديث الأسعار',
            message: 'يمكن المحاولة مرة أخرى بعد لحظات',
            actionLabel: 'إعادة المحاولة',
            onAction: _noop,
          ),
          InlineAlert(
            tone: InlineAlertTone.neutral,
            title: 'الحد الأدنى للتوصيل إلى منطقة ج 100$_nbspج.م',
          ),
          const InlineAlert(
            tone: InlineAlertTone.warning,
            title: 'توقف التوصيل إلى منطقة ج الآن',
            actionLabel: 'تغيير العنوان',
            onAction: _noop,
            secondaryActionLabel: 'استلام من الفرع',
            onSecondaryAction: _noop,
          ),
          const InlineAlert(
            tone: InlineAlertTone.info,
            icon: HikaIcons.moon,
            title: 'مغلق الآن نفتح 11:00 ص',
            message: 'يمكن الطلب لوقت لاحق',
          ),
        ],
      ),
    );
  }
}

/// Snackbars: one button per kind, each opens it at the bottom of the page.
class SnackbarSection extends StatelessWidget {
  const SnackbarSection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Snackbar',
      child: Wrap(
        spacing: HikaSpacing.sm,
        runSpacing: HikaSpacing.sm,
        children: [
          HikaButton.secondary(
            label: 'With action',
            onPressed: () => showHikaSnackbar(
              context,
              'تمت الإضافة إلى السلة',
              actionLabel: 'عرض السلة',
              onAction: _noop,
            ),
          ),
          HikaButton.secondary(
            label: 'Success',
            onPressed: () => showHikaSnackbar(
              context,
              'تم حفظ العنوان',
              tone: HikaSnackbarTone.success,
            ),
          ),
          HikaButton.secondary(
            label: 'Error',
            onPressed: () => showHikaSnackbar(
              context,
              'تعذرت إضافة الصنف بسبب ضعف الاتصال',
              tone: HikaSnackbarTone.error,
              actionLabel: 'إعادة المحاولة',
              onAction: _noop,
            ),
          ),
          HikaButton.secondary(
            label: 'Plain',
            onPressed: () => showHikaSnackbar(context, 'شكرا على تقييمك'),
          ),
          HikaButton.secondary(
            label: 'Undo',
            onPressed: () =>
                showHikaUndoSnackbar(context, 'تم حذف الصنف من السلة', _noop),
          ),
        ],
      ),
    );
  }
}

/// Overlays: buttons that open the confirm dialog (destructive and not) and
/// the bottom sheet (short, and long with a fixed button).
class OverlaysSection extends StatelessWidget {
  const OverlaysSection({super.key});

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Overlays',
      child: Wrap(
        spacing: HikaSpacing.sm,
        runSpacing: HikaSpacing.sm,
        children: [
          HikaButton.secondary(
            label: 'Danger dialog',
            onPressed: () => showHikaDialog(
              context,
              title: 'تسجيل الخروج من الحساب',
              message: 'السلة والنقاط محفوظة في حسابك',
              actionLabel: 'تسجيل الخروج',
              cancelLabel: 'رجوع',
              destructive: true,
            ),
          ),
          HikaButton.secondary(
            label: 'Dialog',
            onPressed: () => showHikaDialog(
              context,
              title: 'تغيير عنوان التوصيل',
              message: 'هتتحدث رسوم التوصيل حسب العنوان الجديد',
              actionLabel: 'تغيير العنوان',
              cancelLabel: 'رجوع',
            ),
          ),
          HikaButton.secondary(
            label: 'Sheet',
            onPressed: () => showHikaBottomSheet<void>(
              context,
              title: 'المساعدة',
              child: const _SheetRows(count: 2),
            ),
          ),
          HikaButton.secondary(
            label: 'Long sheet with button',
            onPressed: () => showHikaBottomSheet<void>(
              context,
              title: 'اختر الفرع',
              bottom: HikaButton.primary(
                label: 'تأكيد',
                onPressed: () => Navigator.of(context).pop(),
                size: HikaButtonSize.large,
              ),
              child: const _SheetRows(count: 20),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sample sheet body: [count] plain rows.
class _SheetRows extends StatelessWidget {
  const _SheetRows({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 1; i <= count; i++) ListTile(title: Text('سطر رقم $i')),
      ],
    );
  }
}

/// Skeleton: a 96 image with a text block, and a 64 circle with a label,
/// shining together (no shine with reduced motion).
class SkeletonSection extends StatelessWidget {
  const SkeletonSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'Skeleton',
      child: HikaShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.lg,
          children: [
            Row(
              spacing: HikaSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: HikaSpacing.sm,
                    children: [
                      SkeletonBox(width: 140, height: 14),
                      SkeletonBox(height: 12),
                      SkeletonBox(width: 64, height: 14),
                    ],
                  ),
                ),
                SkeletonBox(width: 96, height: 96, radius: HikaRadii.md),
              ],
            ),
            Column(
              spacing: HikaSpacing.inline,
              children: [
                SkeletonBox.circle(size: 64),
                SkeletonBox(width: 40, height: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// States: the small ones inside a working screen (offline bar, error block,
/// pull to refresh), then the empty template, the error and offline full
/// screens, each in a framed box of the design's height.
class StatesSection extends StatelessWidget {
  const StatesSection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return const GallerySection(
      title: 'States',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.lg,
        children: [
          OfflineBar(
            message: 'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة',
          ),
          InlineErrorBlock(message: 'تعذر تحميل العروض', onRetry: _noop),
          _StateFrame(height: 160, child: _RefreshDemo()),
          _StateFrame(
            height: 320,
            child: EmptyState(
              illustration: HikaIllustrations.emptyCart,
              title: 'السلة فارغة',
              message: 'ستظهر الأصناف هنا عند إضافتها',
              actionLabel: 'تصفح القائمة',
              onAction: _noop,
            ),
          ),
          _StateFrame(height: 560, child: ErrorFullScreen(onRetry: _noop)),
          _StateFrame(
            height: 560,
            child: OfflineFullScreen(
              message:
                  'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها أول مرة '
                  'وستكتمل الصفحة تلقائيا عند عودة الاتصال',
              onRetry: _noop,
            ),
          ),
        ],
      ),
    );
  }
}

/// A short list to pull down; the refresh takes 1 s.
class _RefreshDemo extends StatelessWidget {
  const _RefreshDemo();

  static Future<void> _refresh() =>
      Future<void>.delayed(const Duration(seconds: 1));

  @override
  Widget build(BuildContext context) {
    return HikaRefresh(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(HikaSpacing.lg),
        children: const [Text('اسحب لأسفل للتحديث')],
      ),
    );
  }
}

/// `HikaStatusView` in a screen-like frame; the chips pick the status.
class StatusViewSection extends StatefulWidget {
  const StatusViewSection({super.key});

  @override
  State<StatusViewSection> createState() => _StatusViewSectionState();
}

class _StatusViewSectionState extends State<StatusViewSection> {
  var _status = ViewStatus.success;

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: 'Status view',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.lg,
        children: [
          Wrap(
            spacing: HikaSpacing.sm,
            runSpacing: HikaSpacing.sm,
            children: [
              for (final status in ViewStatus.values)
                HikaChoiceChip(
                  label: status.name,
                  selected: status == _status,
                  onTap: () => setState(() => _status = status),
                ),
            ],
          ),
          _StateFrame(
            height: 560,
            child: HikaStatusView(
              status: _status,
              builder: (_) => ListView(
                padding: const EdgeInsets.all(HikaSpacing.lg),
                children: const [
                  Text('بيتزا مارجريتا'),
                  Text('فطير مشلتت'),
                  Text('بيتزا خضار'),
                ],
              ),
              skeleton: const Padding(
                padding: EdgeInsets.all(HikaSpacing.lg),
                child: HikaShimmer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: HikaSpacing.sm,
                    children: [
                      SkeletonBox(width: 140, height: 14),
                      SkeletonBox(height: 12),
                      SkeletonBox(width: 64, height: 14),
                    ],
                  ),
                ),
              ),
              empty: const EmptyState(
                illustration: HikaIllustrations.emptyCart,
                title: 'السلة فارغة',
                message: 'ستظهر الأصناف هنا عند إضافتها',
              ),
              onRetry: _noop,
              offlineMessage: 'تحتاج القائمة إلى اتصال بالإنترنت لتحميلها',
              offlineCachedMessage:
                  'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة',
            ),
          ),
        ],
      ),
    );
  }
}

/// A screen-like frame: the states need a bounded height.
class _StateFrame extends StatelessWidget {
  const _StateFrame({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.colors.background,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: child,
    );
  }
}
