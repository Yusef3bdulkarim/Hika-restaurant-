import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';

/// The sheet of back on the transfer page (design `M5-18-Back`, plan 08
/// X26): «الطلب محجوز حتى 10:05 م», a line, «متابعة الدفع» and «العودة إلى
/// الرئيسية».
///
/// The line is «يمكن إرسال الإيصال لاحقا من الرئيسية» when
/// [isUploadingOrUploaded] (P4), else «يمكن رفع الإيصال لاحقا من الرئيسية».
///
/// True only for «العودة إلى الرئيسية». «متابعة الدفع», a drag down, a scrim
/// tap or back close it and the customer stays on the page.
Future<bool> showTransferBackSheet(
  BuildContext context, {
  required DateTime holdUntil,
  required bool isUploadingOrUploaded,
}) async {
  final goHome = await showHikaBottomSheet<bool>(
    // Over the bottom nav too, which is outside the navigator of a tab.
    Navigator.of(context, rootNavigator: true).context,
    child: _TransferBackSheet(
      holdUntil: holdUntil,
      isUploadingOrUploaded: isUploadingOrUploaded,
    ),
  );
  return goHome ?? false;
}

class _TransferBackSheet extends StatelessWidget {
  const _TransferBackSheet({
    required this.holdUntil,
    required this.isUploadingOrUploaded,
  });

  final DateTime holdUntil;
  final bool isUploadingOrUploaded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TransferSheetFrame(
      title: l10n.transferBackTitle(l10n.time(holdUntil.toLocal())),
      line: isUploadingOrUploaded
          ? l10n.transferBackSendLater
          : l10n.transferBackLater,
      children: [
        HikaButton.primary(
          label: l10n.transferContinue,
          size: HikaButtonSize.large,
          onPressed: () => closeTransferSheet(context, false),
        ),
        const SizedBox(height: HikaSpacing.xs),
        Center(
          child: HikaButton.text(
            label: l10n.placedHome,
            onPressed: () => closeTransferSheet(context, true),
          ),
        ),
      ],
    );
  }
}

/// The body of the transfer sheets (designs `M5-18-Back`, `-Method`,
/// `M5-16-TransferWaiting`): the [title] as the header of the sheet, the
/// [line] under it, then [children].
///
/// While [isBusy] (a call runs) the sheet cannot be closed: back and a scrim
/// tap do nothing, a drag down on the body does not move it, and no tap
/// reaches [children]. A drag on the handle strip over the body is outside
/// this widget and still closes it: the call goes on in its bloc.
class TransferSheetFrame extends StatelessWidget {
  const TransferSheetFrame({
    required this.title,
    required this.line,
    required this.children,
    this.isBusy = false,
    super.key,
  });

  final String title;
  final String line;
  final List<Widget> children;
  final bool isBusy;

  // Design values: the gap between the handle, the header and the body.
  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return PopScope(
      canPop: !isBusy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Takes the vertical drag from the sheet while busy.
        onVerticalDragStart: isBusy ? (_) {} : null,
        child: IgnorePointer(
          ignoring: isBusy,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HikaSpacing.lg,
              _gap,
              HikaSpacing.lg,
              HikaSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(title, style: t.h2),
                ),
                const SizedBox(height: HikaSpacing.xs),
                Text(line, style: t.bodySmall.copyWith(color: c.textSecondary)),
                const SizedBox(height: _gap),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Closes the transfer sheet of [context] with [result]. A second quick tap
/// does nothing: it would pop the page under the sheet.
void closeTransferSheet<T>(BuildContext context, T result) {
  if (ModalRoute.isCurrentOf(context) != true) return;
  Navigator.of(context).pop(result);
}
