import 'dart:ui' show SemanticsRole;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_radio_card.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../checkout/domain/entities/checkout_draft.dart';
import '../../../checkout/domain/usecases/get_checkout_options.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_payment.dart';
import '../bloc/transfer_action_bloc.dart';
import 'transfer_back_sheet.dart';

/// The sheet that changes how the waiting order [orderId] is paid (design
/// `M5-18-Method`, plan 08 X24, X25): «تغيير طريقة الدفع», «رقم الطلب ووقت
/// الحجز لن يتغيرا», the other transfer method then cash, and «تأكيد التغيير».
///
/// [current] is the transfer method of the order. The other one shows only
/// when the restaurant has it on: a gray card until [getOptions] answers
/// (asked for pickup, which needs no area: only its transfers are used), no
/// card when it is off or could not be asked. Cash is there at once, paid to
/// the courier or at the branch by [place].
///
/// «تأكيد التغيير» is off until a method is chosen, and sends
/// [TransferMethodChanged] to [bloc], which the caller made and started. While
/// the call runs the button spins and the sheet cannot be closed. Done → the
/// sheet closes: the order itself says what happened. A method switched off
/// goes from the sheet with its message, any other refusal keeps the sheet
/// with its message.
///
/// Cash as [current] throws an [ArgumentError]: it has no transfer page.
Future<void> showChangeMethodSheet(
  BuildContext context, {
  required TransferActionBloc bloc,
  required GetCheckoutOptions getOptions,
  required String orderId,
  required PaymentMethod current,
  required OrderPlace place,
}) {
  final other = switch (current) {
    PaymentMethod.vodafoneCash => PaymentMethod.instapay,
    PaymentMethod.instapay => PaymentMethod.vodafoneCash,
    PaymentMethod.cash => throw ArgumentError.value(
      current,
      'current',
      'not a transfer',
    ),
  };
  return showHikaBottomSheet<void>(
    // Over the bottom nav too, which is outside the navigator of a tab.
    Navigator.of(context, rootNavigator: true).context,
    child: MultiBlocProvider(
      providers: [
        BlocProvider<TransferActionBloc>.value(value: bloc),
        BlocProvider<_TransferOptionsBloc>(
          create: (_) =>
              _TransferOptionsBloc(getOptions)
                ..add(const _TransferOptionsAsked()),
        ),
      ],
      child: _ChangeMethodSheet(orderId: orderId, other: other, place: place),
    ),
  );
}

class _ChangeMethodSheet extends StatefulWidget {
  const _ChangeMethodSheet({
    required this.orderId,
    required this.other,
    required this.place,
  });

  final String orderId;

  /// The transfer method the order does not have.
  final PaymentMethod other;
  final OrderPlace place;

  @override
  State<_ChangeMethodSheet> createState() => _ChangeMethodSheetState();
}

class _ChangeMethodSheetState extends State<_ChangeMethodSheet> {
  /// The card the customer tapped.
  PaymentMethod? _chosen;

  /// The methods the server said are off since the sheet opened.
  final _off = <PaymentMethod>{};

  /// The last refusal, shown until the next tap of «تأكيد التغيير».
  ({TransferActionRefusal reason, PaymentMethod method})? _refused;

  /// The method of the call that runs.
  PaymentMethod? _asked;

  void _confirm(PaymentMethod method) {
    setState(() {
      _refused = null;
      _asked = method;
    });
    context.read<TransferActionBloc>().add(
      TransferMethodChanged(orderId: widget.orderId, method: method),
    );
  }

  void _onEnded(BuildContext context, TransferActionState state) {
    final asked = _asked;
    switch (state) {
      case TransferActionDone():
        closeTransferSheet<void>(context, null);
      case TransferActionRefused(:final reason) when asked != null:
        setState(() {
          _refused = (reason: reason, method: asked);
          if (reason == TransferActionRefusal.methodOff) {
            _off.add(asked);
            if (_chosen == asked) _chosen = null;
          }
        });
      case TransferActionRefused() ||
          TransferActionIdle() ||
          TransferActionWorking():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final other = widget.other;
    final refused = _refused;
    return BlocConsumer<TransferActionBloc, TransferActionState>(
      listenWhen: (_, state) => switch (state) {
        TransferActionDone(kind: TransferActionKind.change) ||
        TransferActionRefused(kind: TransferActionKind.change) => true,
        _ => false,
      },
      listener: _onEnded,
      buildWhen: (previous, state) =>
          (previous is TransferActionWorking) !=
          (state is TransferActionWorking),
      builder: (context, state) {
        final isBusy = state is TransferActionWorking;
        final chosen = _chosen;
        return TransferSheetFrame(
          title: l10n.transferChangeMethod,
          line: l10n.transferChangeHint,
          isBusy: isBusy,
          children: [
            Semantics(
              role: SemanticsRole.radioGroup,
              label: l10n.checkoutPayment,
              container: true,
              explicitChildNodes: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: HikaSpacing.sm,
                children: [
                  if (!_off.contains(other))
                    _OtherTransferCard(
                      method: other,
                      selected: chosen == other,
                      onTap: () => setState(() => _chosen = other),
                    ),
                  HikaRadioCard(
                    title: l10n.payCash,
                    subtitle: switch (widget.place) {
                      DeliveredTo() => l10n.payCashCourier,
                      PickedUp() => l10n.payCashBranch,
                    },
                    icon: HikaIcons.cash,
                    selected: chosen == PaymentMethod.cash,
                    onTap: () => setState(() => _chosen = PaymentMethod.cash),
                  ),
                ],
              ),
            ),
            if (refused != null) ...[
              const SizedBox(height: HikaSpacing.md),
              _RefusalAlert(reason: refused.reason, method: refused.method),
            ],
            const SizedBox(height: _gap),
            HikaButton.primary(
              label: l10n.transferChangeConfirm,
              size: HikaButtonSize.large,
              isLoading: isBusy,
              onPressed: chosen == null ? null : () => _confirm(chosen),
            ),
          ],
        );
      },
    );
  }

  // Design value: the gap over the button.
  static const _gap = 14.0;
}

/// The other transfer method: a gray card while the server is asked, its
/// radio card when it is on, nothing when it is off or could not be asked.
class _OtherTransferCard extends StatelessWidget {
  const _OtherTransferCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  /// A radio card with its 40 icon circle and 14 over and under it.
  static const _cardHeight = 68.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<_TransferOptionsBloc, _TransferOptionsState>(
      builder: (context, state) => switch (state) {
        _TransferOptionsLoading() => const HikaShimmer(
          child: SkeletonBox(height: _cardHeight, radius: HikaRadii.md),
        ),
        _TransferOptionsReady(:final transfers)
            when transfers.contains(method) =>
          HikaRadioCard(
            title: switch (method) {
              PaymentMethod.vodafoneCash => l10n.payVodafone,
              PaymentMethod.instapay => l10n.payInstapay,
              PaymentMethod.cash => l10n.payCash,
            },
            subtitle: l10n.payTransferHint,
            icon: switch (method) {
              PaymentMethod.vodafoneCash => HikaIcons.mobileWallet,
              PaymentMethod.instapay => HikaIcons.transfer,
              PaymentMethod.cash => HikaIcons.cash,
            },
            selected: selected,
            onTap: onTap,
          ),
        _TransferOptionsReady() ||
        _TransferOptionsFailed() => const SizedBox.shrink(),
      },
    );
  }
}

/// Why the change did not happen (plan 08 P4).
class _RefusalAlert extends StatelessWidget {
  const _RefusalAlert({required this.reason, required this.method});

  final TransferActionRefusal reason;

  /// The method that was asked for.
  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (reason) {
      TransferActionRefusal.methodOff => InlineAlert(
        tone: InlineAlertTone.warning,
        title: l10n.transferMethodOff(switch (method) {
          PaymentMethod.vodafoneCash => l10n.payVodafone,
          PaymentMethod.instapay => l10n.payInstapay,
          // Cash is never switched off: the server has no such answer.
          PaymentMethod.cash => l10n.payCash,
        }),
      ),
      TransferActionRefusal.offline => InlineAlert(
        tone: InlineAlertTone.error,
        title: l10n.offlineTitle,
      ),
      // A change has no picture and no sender: these never come for it.
      TransferActionRefusal.failed ||
      TransferActionRefusal.pictureMissing ||
      TransferActionRefusal.senderMissing ||
      TransferActionRefusal.senderInvalid ||
      TransferActionRefusal.senderTooLong => InlineAlert(
        tone: InlineAlertTone.error,
        title: l10n.transferChangeFailed,
      ),
    };
  }
}

/// Asks once which transfer methods are on, for the other transfer card.
sealed class _TransferOptionsEvent extends Equatable {
  const _TransferOptionsEvent();

  @override
  List<Object?> get props => [];
}

final class _TransferOptionsAsked extends _TransferOptionsEvent {
  const _TransferOptionsAsked();
}

sealed class _TransferOptionsState extends Equatable {
  const _TransferOptionsState();

  @override
  List<Object?> get props => [];
}

final class _TransferOptionsLoading extends _TransferOptionsState {
  const _TransferOptionsLoading();
}

final class _TransferOptionsReady extends _TransferOptionsState {
  const _TransferOptionsReady(this.transfers);

  /// The transfer methods that are on.
  final List<PaymentMethod> transfers;

  @override
  List<Object?> get props => [transfers];
}

/// The server could not be asked: cash only (X24).
final class _TransferOptionsFailed extends _TransferOptionsState {
  const _TransferOptionsFailed();
}

/// The transfer methods of the sheet, for as long as it is open. It lives in
/// this file: no other bloc has them without a change, and only this sheet
/// needs them. `checkoutOptions` gives its kept answer for 30 minutes.
class _TransferOptionsBloc
    extends Bloc<_TransferOptionsEvent, _TransferOptionsState> {
  _TransferOptionsBloc(this._getOptions)
    : super(const _TransferOptionsLoading()) {
    on<_TransferOptionsAsked>(_onAsked);
  }

  final GetCheckoutOptions _getOptions;

  Future<void> _onAsked(
    _TransferOptionsAsked event,
    Emitter<_TransferOptionsState> emit,
  ) async {
    final result = await _getOptions((
      method: CheckoutMethod.pickup,
      areaId: null,
      fresh: false,
    ));
    emit(switch (result) {
      ApiSuccess(:final data) => _TransferOptionsReady(data.transfers),
      ApiFailure() => const _TransferOptionsFailed(),
    });
  }
}
