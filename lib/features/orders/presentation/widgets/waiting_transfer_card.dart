import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/order_payment.dart';
import '../bloc/waiting_transfer_bloc.dart';
import 'hold_timer.dart';

/// Where the picture of the waiting order stands, as the card tells it.
enum _Picture {
  /// No picture yet, or its upload failed (plan 08 X33).
  missing,
  uploading,
  ready,
}

typedef _Shown = ({
  String orderId,
  int number,
  DateTime holdUntil,
  _Picture picture,
});

/// The Home card of the order that waits for its transfer (designs
/// `M3-08-OrderHold`, `-OrderHoldSoon`, `-OrderHoldUploading`,
/// `-OrderHoldReady`), with its own margins. The title and the button follow
/// the picture, the colour and the countdown follow the time: blue, amber in
/// the last 10 minutes (X2, X32). Nothing, with no gap, when no order waits.
///
/// Reads [WaitingTransferBloc] for itself. In the last 10 minutes only the
/// card builds again every second, never the page around it.
class WaitingTransferCard extends StatelessWidget {
  const WaitingTransferCard({
    required this.onOpen,
    this.clock = DateTime.now,
    super.key,
  });

  /// Opens the transfer page of the order with this id.
  final ValueChanged<String> onOpen;

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<WaitingTransferBloc, WaitingTransferState, _Shown?>(
      selector: _shownOf,
      builder: (context, shown) {
        if (shown == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            HikaSpacing.screenMargin,
            HikaSpacing.lg,
            HikaSpacing.screenMargin,
            0,
          ),
          child: HoldTimer(
            end: shown.holdUntil,
            clock: clock,
            builder: (context, left) => _Card(
              shown: shown,
              left: left,
              onOpen: () => onOpen(shown.orderId),
            ),
          ),
        );
      },
    );
  }

  /// A record, so a new upload fraction does not build the card again.
  static _Shown? _shownOf(WaitingTransferState state) {
    final order = state.order;
    if (order == null || state.end != null) return null;
    return switch (order.payment) {
      TransferPayment(:final holdUntil) => (
        orderId: order.id,
        number: order.number,
        holdUntil: holdUntil,
        picture: switch (state.receipt) {
          ReceiptEmpty() || ReceiptFailed() => _Picture.missing,
          ReceiptUploading() => _Picture.uploading,
          ReceiptUploaded() => _Picture.ready,
        },
      ),
      CashPayment() => null,
    };
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.shown, required this.left, required this.onOpen});

  final _Shown shown;

  /// Null while more than 10 minutes are left.
  final Duration? left;
  final VoidCallback onOpen;

  // Design values, off the scales.
  static const _gap = 14.0;
  static const _badgeSize = 44.0;
  static const _textGap = 2.0;
  static const _endGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final left = this.left;
    final (background, iconColor) = left == null
        ? (c.infoBg, c.infoFg)
        : (c.warningBg, c.warningIcon);
    final icon = switch ((left, shown.picture)) {
      (_?, _) => HikaIcons.clock,
      (null, _Picture.ready) => HikaIcons.success,
      (null, _Picture.missing || _Picture.uploading) => HikaIcons.orders,
    };
    final secondary = c.textSecondary;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(HikaSpacing.lg),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(HikaRadii.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: HikaSpacing.md,
              children: [
                Container(
                  width: _badgeSize,
                  height: _badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                  ),
                  child: HikaIcon(icon, color: iconColor),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _textGap,
                    children: [
                      Text(switch (shown.picture) {
                        _Picture.missing => l10n.homeHoldTitle,
                        _Picture.uploading => l10n.homeHoldUploading,
                        _Picture.ready => l10n.homeHoldReady,
                      }, style: t.title.copyWith(color: c.textPrimary)),
                      Text(
                        l10n.transferBackTitle(
                          l10n.time(shown.holdUntil.toLocal()),
                        ),
                        style: t.caption.copyWith(color: secondary),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: _endGap,
                  children: [
                    Text(
                      l10n.homeHoldOrder(shown.number),
                      style: t.micro.copyWith(color: secondary),
                    ),
                    if (left != null)
                      HoldCountdown(
                        left: left,
                        style: t.price.copyWith(color: c.warningFg),
                      ),
                  ],
                ),
              ],
            ),
            switch (shown.picture) {
              _Picture.missing => HikaButton.primary(
                label: l10n.homeHoldUpload,
                onPressed: onOpen,
              ),
              _Picture.uploading => HikaButton.secondary(
                label: l10n.transferContinue,
                onPressed: onOpen,
              ),
              _Picture.ready => HikaButton.primary(
                label: l10n.transferContinue,
                onPressed: onOpen,
              ),
            },
          ],
        ),
      ),
    );
  }
}
