import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../bloc/transfer_action_bloc.dart';
import 'transfer_back_sheet.dart';

/// What the customer did in [showWaitingTransferSheet].
enum WaitingTransferChoice {
  /// «متابعة الدفع»: the waiting order is opened (X30).
  continuePayment,

  /// «إلغاء الطلب السابق» ended: the order was cancelled, or did not wait any
  /// more (X31).
  cancelled,
}

/// The sheet of a transfer order sent while an earlier one, [orderId], still
/// waits for its transfer (design `M5-16-TransferWaiting`, plan 08 X30, X31):
/// «يوجد طلب في انتظار التحويل», its line, «متابعة الدفع» and «إلغاء الطلب
/// السابق».
///
/// «إلغاء الطلب السابق» sends [TransferCancelled] to [bloc], which the caller
/// made and started. While the call runs it spins and the sheet cannot be
/// closed. Done → the sheet closes with [WaitingTransferChoice.cancelled];
/// refused → the sheet stays with «تعذر إلغاء الطلب السابق», or «لا يوجد اتصال
/// بالإنترنت».
///
/// Null when it was closed with no choice.
Future<WaitingTransferChoice?> showWaitingTransferSheet(
  BuildContext context, {
  required TransferActionBloc bloc,
  required String orderId,
}) => showHikaBottomSheet<WaitingTransferChoice>(
  // Over the bottom nav too, which is outside the navigator of a tab.
  Navigator.of(context, rootNavigator: true).context,
  child: BlocProvider<TransferActionBloc>.value(
    value: bloc,
    child: _WaitingTransferSheet(orderId: orderId),
  ),
);

class _WaitingTransferSheet extends StatefulWidget {
  const _WaitingTransferSheet({required this.orderId});

  final String orderId;

  @override
  State<_WaitingTransferSheet> createState() => _WaitingTransferSheetState();
}

class _WaitingTransferSheetState extends State<_WaitingTransferSheet> {
  /// The last refusal, shown until the next tap of «إلغاء الطلب السابق».
  TransferActionRefusal? _refused;

  void _cancel() {
    setState(() => _refused = null);
    context.read<TransferActionBloc>().add(TransferCancelled(widget.orderId));
  }

  void _onEnded(BuildContext context, TransferActionState state) {
    switch (state) {
      case TransferActionDone():
        closeTransferSheet(context, WaitingTransferChoice.cancelled);
      case TransferActionRefused(:final reason):
        setState(() => _refused = reason);
      case TransferActionIdle() || TransferActionWorking():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final refused = _refused;
    return BlocConsumer<TransferActionBloc, TransferActionState>(
      listenWhen: (_, state) => switch (state) {
        TransferActionDone(kind: TransferActionKind.cancel) ||
        TransferActionRefused(kind: TransferActionKind.cancel) => true,
        _ => false,
      },
      listener: _onEnded,
      buildWhen: (previous, state) =>
          (previous is TransferActionWorking) !=
          (state is TransferActionWorking),
      builder: (context, state) {
        final isBusy = state is TransferActionWorking;
        return TransferSheetFrame(
          title: l10n.transferWaitingTitle,
          line: l10n.transferWaitingHint,
          isBusy: isBusy,
          children: [
            if (refused != null) ...[
              InlineAlert(
                tone: InlineAlertTone.error,
                title: switch (refused) {
                  TransferActionRefusal.offline => l10n.offlineTitle,
                  // A cancel has no method, picture or sender: only failed
                  // comes besides offline.
                  TransferActionRefusal.failed ||
                  TransferActionRefusal.methodOff ||
                  TransferActionRefusal.pictureMissing ||
                  TransferActionRefusal.senderMissing ||
                  TransferActionRefusal.senderInvalid ||
                  TransferActionRefusal.senderTooLong =>
                    l10n.transferCancelOldFailed,
                },
              ),
              const SizedBox(height: _gap),
            ],
            HikaButton.primary(
              label: l10n.transferContinue,
              size: HikaButtonSize.large,
              onPressed: () => closeTransferSheet(
                context,
                WaitingTransferChoice.continuePayment,
              ),
            ),
            const SizedBox(height: HikaSpacing.xs),
            Center(
              child: HikaButton.danger(
                label: l10n.transferCancelOld,
                isLoading: isBusy,
                onPressed: _cancel,
              ),
            ),
          ],
        );
      },
    );
  }

  // Design value: the gap between the blocks of the sheet.
  static const _gap = 14.0;
}
