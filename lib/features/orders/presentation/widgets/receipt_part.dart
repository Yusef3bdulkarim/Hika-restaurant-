import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/dashed_border_painter.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../domain/entities/receipt.dart';
import '../bloc/waiting_transfer_bloc.dart';
import 'transfer_account_part.dart';

/// Step 2 of the transfer page: the box of the receipt picture in each
/// [ReceiptState] (designs `M5-18-Empty`, `-Uploading`, `-Uploaded`,
/// `-Failed`, `-BadFile`, `-Denied`), then the hint under it. The box shows
/// the real picture (plan 08 X12); a picture that is gone from the phone
/// leaves the gray drawing, with no error (X15). Each new state is read by
/// screen readers when it appears, the percent of the upload is not.
/// [locked] takes every tap while the receipt is being sent (X22), and the
/// part keeps its look (`M5-18-Sending`). The page gives the side margins.
class ReceiptPart extends StatelessWidget {
  const ReceiptPart({
    required this.receipt,
    required this.locked,
    required this.onGallery,
    required this.onCamera,
    required this.onRetry,
    required this.onChooseAgain,
    required this.onOpenSettings,
    super.key,
  });

  final ReceiptState receipt;

  /// The receipt is being sent: no tap works.
  final bool locked;

  /// «من المعرض», in the empty box and when the camera is not allowed.
  final VoidCallback onGallery;

  /// «الكاميرا», in the empty box.
  final VoidCallback onCamera;

  /// «إعادة المحاولة», after an upload that did not end.
  final VoidCallback onRetry;

  /// «تغيير الصورة» of an uploaded picture, and «اختيار صورة أخرى» after a
  /// bad one: the page says where the new picture comes from.
  final VoidCallback onChooseAgain;

  /// «فتح الإعدادات», when the camera is not allowed.
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return IgnorePointer(
      ignoring: locked,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransferStepTitle(number: 2, title: l10n.receiptStep),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: HikaSpacing.sm,
            children: [
              ...switch (receipt) {
                ReceiptEmpty(problem: null) => [
                  const _EmptyBox(),
                  _TwoButtons(
                    gallery: onGallery,
                    other: HikaButton.secondary(
                      label: l10n.receiptCamera,
                      icon: HikaIcons.camera,
                      onPressed: onCamera,
                    ),
                  ),
                ],
                ReceiptEmpty(problem: ReceiptProblem.badFile) => [
                  _MessageBox(
                    thumb: const _BadThumb(),
                    message: l10n.receiptBad,
                    action: l10n.receiptOther,
                    onAction: onChooseAgain,
                  ),
                ],
                ReceiptEmpty(problem: ReceiptProblem.cameraDenied) => [
                  const _DeniedBox(),
                  _TwoButtons(
                    gallery: onGallery,
                    other: HikaButton.secondary(
                      label: l10n.openSettings,
                      onPressed: onOpenSettings,
                    ),
                  ),
                ],
                ReceiptUploading(:final picture, :final fraction) => [
                  _UploadingBox(picture: picture, fraction: fraction),
                ],
                ReceiptUploaded(:final picture) => [
                  _UploadedBox(picture: picture, onChange: onChooseAgain),
                ],
                ReceiptFailed(:final picture) => [
                  _MessageBox(
                    thumb: Opacity(
                      opacity: _failedThumbOpacity,
                      child: _PictureThumb(picture),
                    ),
                    message: l10n.receiptFailed,
                    action: l10n.retry,
                    onAction: onRetry,
                  ),
                ],
              },
              Text(
                l10n.receiptHint,
                style: context.textStyles.caption.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Design value: the picture of a failed upload is faded.
  static const _failedThumbOpacity = 0.6;
}

/// The frame of the box (design values: at least 160 high, 16 inside).
class _Box extends StatelessWidget {
  const _Box({required this.child, this.isError = false});

  final Widget child;

  /// A red border, thicker.
  final bool isError;

  static const _minHeight = 160.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.all(HikaSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HikaRadii.md),
        border: isError
            ? Border.all(color: c.errorFg, width: 1.5)
            : Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// The dashed box with «رفع صورة الإيصال».
class _EmptyBox extends StatelessWidget {
  const _EmptyBox();

  // Design values, off the 4 scale.
  static const _iconSize = 28.0;
  static const _gap = 6.0;
  static const _borderWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: c.borderStrong,
        radius: HikaRadii.md,
        strokeWidth: _borderWidth,
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: _Box._minHeight),
        padding: const EdgeInsets.all(HikaSpacing.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.upload, size: _iconSize, color: c.textPrimary),
            Text(
              AppLocalizations.of(context).receiptUpload,
              textAlign: TextAlign.center,
              style: context.textStyles.bodySemibold.copyWith(
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «الوصول إلى الكاميرا غير مسموح» and its hint, read when it appears.
class _DeniedBox extends StatelessWidget {
  const _DeniedBox();

  // Design value, off the 4 scale.
  static const _iconSize = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return _Box(
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: HikaSpacing.xs,
          children: [
            HikaIcon(HikaIcons.camera, size: _iconSize, color: c.textSecondary),
            Text(
              l10n.receiptDenied,
              textAlign: TextAlign.center,
              style: context.textStyles.bodySemibold.copyWith(
                color: c.textPrimary,
              ),
            ),
            Text(
              l10n.receiptDeniedHint,
              textAlign: TextAlign.center,
              style: context.textStyles.caption.copyWith(
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «من المعرض» and [other], side by side, the same width.
class _TwoButtons extends StatelessWidget {
  const _TwoButtons({required this.gallery, required this.other});

  final VoidCallback gallery;
  final Widget other;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: HikaSpacing.sm,
      children: [
        Expanded(
          child: HikaButton.secondary(
            label: AppLocalizations.of(context).receiptGallery,
            icon: HikaIcons.gallery,
            onPressed: gallery,
          ),
        ),
        Expanded(child: other),
      ],
    );
  }
}

/// The thumb, then what goes on with the picture.
class _ThumbRow extends StatelessWidget {
  const _ThumbRow({required this.thumb, required this.child});

  final Widget thumb;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: HikaSpacing.lg,
      children: [
        ExcludeSemantics(child: thumb),
        Expanded(child: child),
      ],
    );
  }
}

/// «جار الرفع» with the percent and its bar.
class _UploadingBox extends StatelessWidget {
  const _UploadingBox({required this.picture, required this.fraction});

  final ReceiptPicture picture;
  final double fraction;

  // Design value, off the 4 scale.
  static const _barHeight = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final style = context.textStyles.bodySemibold.copyWith(
      color: c.textPrimary,
    );
    // Rounded down: 100 % only once all of it was sent.
    final percent = (fraction * 100).floor();
    return _Box(
      child: _ThumbRow(
        thumb: _PictureThumb(picture),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: HikaSpacing.sm,
          children: [
            Row(
              spacing: HikaSpacing.sm,
              children: [
                // Only the state is read when it appears, not each percent.
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(l10n.receiptUploading, style: style),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    l10n.receiptPercent(percent),
                    textDirection: TextDirection.ltr,
                    style: style,
                  ),
                ),
              ],
            ),
            Semantics(
              // Read as a percent, as the progress bar of Material is.
              role: SemanticsRole.progressBar,
              value: '$percent',
              minValue: '0',
              maxValue: '100',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(HikaRadii.full),
                child: Container(
                  height: _barHeight,
                  color: c.surfaceMuted,
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: fraction,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(HikaRadii.full),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «تم رفع الصورة» and «تغيير الصورة».
class _UploadedBox extends StatelessWidget {
  const _UploadedBox({required this.picture, required this.onChange});

  final ReceiptPicture picture;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return _Box(
      child: _ThumbRow(
        thumb: _PictureThumb(picture, isUploaded: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.sm,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.receiptUploaded,
                style: context.textStyles.bodySemibold.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
            // No side space: the label lines up with the line above it.
            HikaLinkButton(
              label: l10n.receiptChange,
              padding: 0,
              onPressed: onChange,
            ),
          ],
        ),
      ),
    );
  }
}

/// A red box: the [thumb], the error [message], read when it appears, and
/// the [action] button under it.
class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.thumb,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final Widget thumb;
  final String message;
  final String action;
  final VoidCallback onAction;

  // Design values, off the 4 scale.
  static const _iconSize = 18.0;
  static const _iconTop = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Box(
      isError: true,
      child: _ThumbRow(
        thumb: thumb,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.sm,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: HikaSpacing.inline,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: _iconTop),
                  child: HikaIcon(
                    HikaIcons.error,
                    size: _iconSize,
                    color: c.errorFg,
                  ),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: context.textStyles.labelStrong.copyWith(
                        color: c.errorFg,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Hugs its label (the secondary button fills the width otherwise).
            IntrinsicWidth(
              child: HikaButton.secondary(label: action, onPressed: onAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// The size of the thumb (design values).
const _thumbWidth = 88.0;
const _thumbHeight = 120.0;

/// The chosen picture in the small frame, over the gray drawing: the drawing
/// shows while it loads, and stays when the file is gone (X15). The picture
/// is decoded at the size of the frame, not at its own. An uploaded one has
/// the check mark on its corner.
class _PictureThumb extends StatelessWidget {
  const _PictureThumb(this.picture, {this.isUploaded = false});

  final ReceiptPicture picture;
  final bool isUploaded;

  // Design values, off the 4 scale.
  static const _markSize = 28.0;
  static const _markIconSize = 16.0;
  static const _markOffset = -8.0;
  static const _markBorder = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = (_thumbWidth * MediaQuery.devicePixelRatioOf(context))
        .round();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(HikaRadii.sm),
          child: SizedBox(
            width: _thumbWidth,
            height: _thumbHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const _ReceiptDrawing(),
                Image.file(
                  File(picture.path),
                  cacheWidth: width,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        if (isUploaded)
          PositionedDirectional(
            end: _markOffset,
            bottom: _markOffset,
            child: Container(
              width: _markSize,
              height: _markSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.textPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: c.surface, width: _markBorder),
              ),
              child: HikaIcon(
                HikaIcons.check,
                size: _markIconSize,
                color: c.onPrimary,
              ),
            ),
          ),
      ],
    );
  }
}

/// The gray drawing of a receipt: three lines and the amount.
class _ReceiptDrawing extends StatelessWidget {
  const _ReceiptDrawing();

  // Design values, off the 4 scale.
  static const _padding = EdgeInsets.symmetric(vertical: 12, horizontal: 10);
  static const _gap = 6.0;
  static const _line = 6.0;
  static const _amount = 10.0;
  static const _radius = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.surfaceMuted,
      child: Padding(
        padding: _padding,
        child: Column(
          spacing: _gap,
          children: [
            _bar(0.6, _line, c.borderStrong),
            _bar(0.9, _line, c.border),
            _bar(0.8, _line, c.border),
            const Spacer(),
            _bar(0.7, _amount, c.borderStrong),
          ],
        ),
      ),
    );
  }

  Widget _bar(double widthFactor, double height, Color color) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(_radius),
        ),
      ),
    ),
  );
}

/// The thumb of a file that cannot be opened: the crossed picture on red.
class _BadThumb extends StatelessWidget {
  const _BadThumb();

  // Design value.
  static const _iconSize = 32.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _thumbWidth,
      height: _thumbHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.errorBg,
        borderRadius: BorderRadius.circular(HikaRadii.sm),
      ),
      child: HikaIcon(HikaIcons.imageOff, size: _iconSize, color: c.errorFg),
    );
  }
}
