import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/dial_phone.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_bottom_sheet.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/hika_spinner.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/inline_error_block.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../checkout/domain/usecases/get_checkout_options.dart';
import '../../../connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_payment.dart';
import '../../domain/entities/receipt.dart';
import '../bloc/transfer_action_bloc.dart';
import '../bloc/waiting_transfer_bloc.dart';
import '../widgets/change_method_sheet.dart';
import '../widgets/hold_over_view.dart';
import '../widgets/hold_strip.dart';
import '../widgets/receipt_part.dart';
import '../widgets/sender_field.dart';
import '../widgets/transfer_account_part.dart';
import '../widgets/transfer_back_sheet.dart';
import '../widgets/transfer_footer.dart';

/// Not known yet counts as online: the call itself will tell.
bool _isOnline(ConnectivityState state) => state is! ConnectivityOffline;

/// The receipt is on its way, or was sent and the page waits for the order
/// to change (X22, X23): the page is locked.
bool _isSending(TransferActionState state) => switch (state) {
  TransferActionWorking(kind: TransferActionKind.submit) ||
  TransferActionDone(kind: TransferActionKind.submit) => true,
  TransferActionIdle() ||
  TransferActionWorking() ||
  TransferActionDone() ||
  TransferActionRefused() => false,
};

/// What the body of the page shows.
enum _Body { loading, offline, failed, waiting, holdOver }

/// Page 18, the transfer of the waiting order [orderId] (design `M5-18-*`,
/// plan 08 X1, X5, X13, X22-X26): the strip of the hold, step 1 with the
/// account, step 2 with the picture, the sender, «تغيير طريقة الدفع» and the
/// fixed «إرسال الإيصال».
///
/// What it shows comes from the app's [WaitingTransferBloc]; the calls go
/// to the [TransferActionBloc] of the page, which it tells the connection
/// the [ConnectivityBloc] knows. The restaurant phone comes from the
/// [AppConfigBloc], and «إضافة الأصناف إلى السلة» goes to the [CartBloc]. All
/// of them come from the context.
///
/// The order decides (X1): opened for an order that is not followed, it is
/// followed. Sent, or changed to cash → [onSettled] with the order id, once
/// the order itself changed (X23, X25). Cancelled by the customer →
/// [onHome]. The hold is over → its view, with its buttons. A sheet that is
/// open closes when the order ends, and so does the keyboard.
///
/// Back opens the back sheet while the order waits (X26), does nothing while
/// the receipt is sent (X22), and leaves the page with no sheet otherwise.
/// «العودة إلى الرئيسية» there is [onHome].
///
/// The account (X5): signed out or session lost → the page stays as it is;
/// the same account back → it goes on; another one → [onHome].
///
/// [accountPhone] is the phone of the account from the phone's copy, null
/// when it is not known: no «استخدام رقمي» (X21). [launcher] opens InstaPay,
/// the settings of the app and the dialer. [getOptions] asks the method
/// sheet for the transfer methods that are on. [onCart] opens the cart.
/// [clock] is the current time; tests pass a fake one.
class TransferPage extends StatefulWidget {
  const TransferPage({
    required this.orderId,
    required this.accountPhone,
    required this.launcher,
    required this.getOptions,
    required this.onSettled,
    required this.onHome,
    required this.onCart,
    this.clock = DateTime.now,
    super.key,
  });

  final String orderId;
  final String? accountPhone;
  final UrlLauncherService launcher;
  final GetCheckoutOptions getOptions;
  final ValueChanged<String> onSettled;
  final VoidCallback onHome;
  final VoidCallback onCart;
  final DateTime Function() clock;

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage>
    with WidgetsBindingObserver {
  // Kept: `dispose` cannot read them from the context.
  late final WaitingTransferBloc _transfer;
  late final TransferActionBloc _action;

  final _sender = TextEditingController();
  final _senderFocus = FocusNode();
  final _senderError = ValueNotifier<SenderError?>(null);

  /// The sender field, to bring it on the screen with its error.
  final _senderKey = GlobalKey();

  /// The account the page is for, null until one is known.
  String? _uid;

  /// The sheet open over the page, null when there is none. A second tap
  /// while one is open opens nothing.
  Route<Object?>? _sheet;

  /// «إضافة الأصناف إلى السلة» waits for the answer of the cart.
  bool _isAdding = false;

  /// «فتح InstaPay» waits for the launcher: a second tap opens nothing.
  bool _isOpeningInstapay = false;

  /// Where the page goes once it is the top one, null while it stays. The
  /// first way out wins.
  VoidCallback? _exit;

  /// [_exit] is on its way: asked once.
  bool _isLeaving = false;

  /// The first `didChangeDependencies` ran.
  bool _isStarted = false;

  /// The height of the keyboard at the last change of the screen.
  double _keyboardInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _transfer = context.read<WaitingTransferBloc>()
      ..add(const TransferPageShown(true));
    _action = context.read<TransferActionBloc>()
      ..add(
        TransferActionOnlineChanged(
          _isOnline(context.read<ConnectivityBloc>().state),
        ),
      );
    final state = _transfer.state;
    _uid = state.uid;
    if (state.orderId == widget.orderId) _sender.text = state.sender;
    _follow(state);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // An order that ended before the page opened: the route is needed to
    // leave, so not in `initState`.
    if (!_isStarted) {
      _isStarted = true;
      _onEnd(_ownState);
    }
    // Read every time: it is a dependency, so a route that closes over this
    // one comes back here.
    if (ModalRoute.isCurrentOf(context) == true) _leaveWhenTop();
  }

  /// The keyboard opens over the error, as the field takes the focus with
  /// it: the error line is kept above it, once the page is laid out at the
  /// new height. The field keeps only its caret there.
  @override
  void didChangeMetrics() {
    final inset = View.of(context).viewInsets.bottom;
    final isOpening = inset > _keyboardInset;
    _keyboardInset = inset;
    if (isOpening && _senderError.value != null && _senderFocus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSender());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _transfer.add(const TransferPageShown(false));
    _sender.dispose();
    _senderFocus.dispose();
    _senderError.dispose();
    super.dispose();
  }

  WaitingTransferState get _ownState => _transfer.state;

  /// The bloc follows the order of the page, once there is an account.
  void _follow(WaitingTransferState state) {
    if (state.uid != null && state.orderId != widget.orderId) {
      _transfer.add(TransferFollowed(widget.orderId));
    }
  }

  /// Session lost or signed out → the page stays (X5). The same account →
  /// its order is followed again. Another one → home.
  void _onAccountChanged(BuildContext context, WaitingTransferState state) {
    final uid = state.uid;
    if (uid == null) return;
    final own = _uid ??= uid;
    if (uid != own) {
      _leave(widget.onHome);
      return;
    }
    _follow(state);
  }

  /// The order of the page is followed again: the field shows the sender
  /// the phone kept.
  void _onOrderFollowed(BuildContext context, WaitingTransferState state) {
    if (state.orderId == widget.orderId) _sender.text = state.sender;
  }

  /// The other transfer now: the bloc dropped the sender, the field is
  /// emptied (P2).
  void _onMethodChanged(BuildContext context, WaitingTransferState state) {
    _sender.clear();
    _senderError.value = null;
  }

  void _onEnded(BuildContext context, WaitingTransferState state) =>
      _onEnd(state);

  /// The order does not wait any more: an open sheet and the keyboard
  /// close. Sent or cash → page 19, cancelled → home, hold over → its view.
  void _onEnd(WaitingTransferState state) {
    final end = state.end;
    if (end == null || state.orderId != widget.orderId) return;
    _closeSheet();
    _senderFocus.unfocus();
    switch (end) {
      case TransferSettled(:final orderId):
        _leave(() => widget.onSettled(orderId));
      case TransferDropped():
        _leave(widget.onHome);
      case TransferHoldOver():
        break;
    }
  }

  void _onNotice(BuildContext context, WaitingTransferState state) {
    final notice = state.notice;
    if (notice == null) return;
    final l10n = AppLocalizations.of(context);
    showHikaSnackbar(context, switch (notice.kind) {
      ReceiptNoticeKind.badFile => l10n.receiptBad,
      ReceiptNoticeKind.cameraDenied => l10n.receiptDenied,
      ReceiptNoticeKind.cameraFailed => l10n.receiptCameraFailed,
      ReceiptNoticeKind.galleryFailed => l10n.receiptGalleryFailed,
    }, tone: HikaSnackbarTone.error);
  }

  /// A call that ended well → the order is watched for its change. The
  /// refusals of the method sheet stay in the sheet.
  void _onActionEnded(BuildContext context, TransferActionState state) {
    switch (state) {
      case TransferActionDone():
        _transfer.add(const TransferAnswered());
      case TransferActionRefused(
        kind: TransferActionKind.submit,
        :final reason,
      ):
        _onSendRefused(reason);
      case TransferActionRefused() ||
          TransferActionIdle() ||
          TransferActionWorking():
        break;
    }
  }

  void _onSendRefused(TransferActionRefusal reason) {
    final l10n = AppLocalizations.of(context);
    switch (reason) {
      case TransferActionRefusal.senderMissing:
        _showSenderError(SenderError.missing);
      case TransferActionRefusal.senderInvalid:
        _showSenderError(SenderError.invalid);
      // Cannot happen: the field stops at 60. The field shows it, with no
      // text of its own.
      case TransferActionRefusal.senderTooLong:
        _showSenderError(null);
      case TransferActionRefusal.pictureMissing:
        _transfer.add(const TransferPictureMissing());
      case TransferActionRefusal.offline:
        _sayNotSent(l10n.offlineTitle);
      case TransferActionRefusal.failed:
        _sayNotSent(l10n.transferSendFailed);
      case TransferActionRefusal.methodOff:
        final method = switch (_ownState.order?.payment) {
          TransferPayment(method: PaymentMethod.instapay) => l10n.payInstapay,
          _ => l10n.payVodafone,
        };
        showHikaSnackbar(
          context,
          l10n.transferMethodOff(method),
          tone: HikaSnackbarTone.error,
        );
    }
  }

  /// The error under the field, the field focused and on the screen.
  void _showSenderError(SenderError? error) {
    _senderError.value = error;
    _senderFocus.requestFocus();
    // The error line is not built yet.
    unawaited(WidgetsBinding.instance.endOfFrame.then((_) => _revealSender()));
  }

  /// Scrolls only as far as needed to show the whole sender part, with its
  /// error line, above the footer and the keyboard.
  void _revealSender() {
    if (!mounted) return;
    _senderKey.currentContext?.findRenderObject()?.showOnScreen();
  }

  /// With «إعادة المحاولة», which does nothing once the page is closed.
  void _sayNotSent(String message) {
    showHikaSnackbar(
      context,
      message,
      tone: HikaSnackbarTone.error,
      actionLabel: AppLocalizations.of(context).retry,
      onAction: () {
        if (mounted) _send();
      },
    );
  }

  void _onConnectionChanged(BuildContext context, ConnectivityState state) {
    _action.add(TransferActionOnlineChanged(_isOnline(state)));
  }

  /// The items were joined to the cart → the cart opens. Not saved → said,
  /// and the customer can tap again.
  void _onCartNotice(BuildContext context, CartState state) {
    final notice = state.notice;
    if (!_isAdding ||
        notice is! CartReturnedNotice ||
        notice.orderId != widget.orderId) {
      return;
    }
    _isAdding = false;
    switch (notice.result) {
      case CartReturnResult.returned:
        _leave(widget.onCart);
      case CartReturnResult.cartBusy || CartReturnResult.failed:
        showHikaSnackbar(
          context,
          AppLocalizations.of(context).cartSaveFailed,
          tone: HikaSnackbarTone.error,
        );
    }
  }

  void _send() {
    final state = _ownState;
    final payment = state.order?.payment;
    final receipt = state.receipt;
    if (state.orderId != widget.orderId ||
        state.end != null ||
        payment is! TransferPayment ||
        receipt is! ReceiptUploaded) {
      return;
    }
    _senderFocus.unfocus();
    _action.add(
      TransferSubmitted(
        orderId: widget.orderId,
        method: payment.method,
        file: receipt.file,
        sender: _sender.text,
      ),
    );
  }

  void _onSenderChanged(String text) {
    _senderError.value = null;
    _transfer.add(TransferSenderChanged(text));
  }

  void _askPicture(ReceiptSource source) =>
      _transfer.add(TransferPictureAsked(source));

  /// «تغيير الصورة» and «اختيار صورة أخرى»: the gallery or the camera.
  Future<void> _chooseAgain() async {
    final source = await _openSheet(
      () => showHikaBottomSheet<ReceiptSource>(
        // Over the bottom nav too, which is outside the navigator of a tab.
        Navigator.of(context, rootNavigator: true).context,
        child: const _SourceSheet(),
      ),
    );
    if (source != null && mounted) _askPicture(source);
  }

  Future<void> _openInstapay() async {
    if (_isOpeningInstapay) return;
    final link = switch (_ownState.order?.payment) {
      TransferPayment(account: InstapayAccount(:final link)) => link,
      _ => null,
    };
    _isOpeningInstapay = true;
    final result = await widget.launcher.openWebPage(link);
    _isOpeningInstapay = false;
    if (result is ApiFailure && mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).transferInstapayFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  Future<void> _openSettings() async {
    final result = await widget.launcher.openAppSettings();
    if (result is ApiFailure && mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).settingsOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  Future<void> _changeMethod() async {
    final state = _ownState;
    final order = state.order;
    final payment = order?.payment;
    if (order == null || payment is! TransferPayment || state.end != null) {
      return;
    }
    await _openSheet(
      () => showChangeMethodSheet(
        context,
        bloc: _action,
        getOptions: widget.getOptions,
        orderId: widget.orderId,
        current: payment.method,
        place: order.place,
      ),
    );
  }

  /// Back: the sheet while the order waits (X26), nothing while the receipt
  /// is sent (X22).
  Future<void> _onBack() async {
    if (_isSending(_action.state)) return;
    final state = _ownState;
    final payment = state.order?.payment;
    if (payment is! TransferPayment) return;
    final goHome = await _openSheet(
      () => showTransferBackSheet(
        context,
        holdUntil: payment.holdUntil,
        isUploadingOrUploaded: switch (state.receipt) {
          ReceiptUploading() || ReceiptUploaded() => true,
          ReceiptEmpty() || ReceiptFailed() => false,
        },
      ),
    );
    if (goHome == true && mounted) _leave(widget.onHome);
  }

  void _addToCart() {
    if (_isAdding) return;
    final end = _ownState.end;
    if (end is! TransferHoldOver) return;
    final order = end.order;
    _isAdding = true;
    context.read<CartBloc>().add(
      CartOrderReturned(
        orderId: order.id,
        lines: order.lines,
        promoCode: order.promoCode,
        onlyIfEmpty: false,
      ),
    );
  }

  Future<void> _call(String? phone) async {
    if (phone != null) await dialPhone(context, widget.launcher, phone);
  }

  /// Runs [open], which pushes a sheet over the page and ends when it is
  /// closed. Null when one is open already.
  Future<T?> _openSheet<T>(Future<T?> Function() open) async {
    if (_sheet != null) return null;
    // The sheet would give the focus back to the field when it closes, and
    // the keyboard would open again by itself.
    _senderFocus.unfocus();
    final opened = open();
    // The sheet was pushed at once: it is the top route of the root
    // navigator. The predicate stops at it, so nothing is popped.
    Navigator.of(context, rootNavigator: true).popUntil((route) {
      _sheet = route;
      return true;
    });
    try {
      return await opened;
    } finally {
      _sheet = null;
    }
  }

  void _closeSheet() {
    final sheet = _sheet;
    if (sheet == null || !sheet.isActive) return;
    final navigator = sheet.navigator;
    if (navigator == null) return;
    if (sheet.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(sheet);
    }
  }

  /// Leaves the page by [go] once it is the top one: nothing is opened over
  /// a sheet of the app or the account, as a `go()` there would leave the
  /// account gate set for ever (known issue auth 08 #2). The first way out
  /// wins.
  void _leave(VoidCallback go) {
    _exit ??= go;
    _leaveWhenTop();
  }

  void _leaveWhenTop() {
    final exit = _exit;
    if (exit == null || _isLeaving || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _isLeaving = true;
    // The router cannot change while it builds. A way out that comes with no
    // change on the screen asks for the frame itself.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) exit();
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final orderId = widget.orderId;
    bool isOwn(WaitingTransferState state) => state.orderId == orderId;
    return MultiBlocListener(
      listeners: [
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (previous, current) => previous.uid != current.uid,
          listener: _onAccountChanged,
        ),
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (previous, current) =>
              previous.orderId != current.orderId,
          listener: _onOrderFollowed,
        ),
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (previous, current) =>
              isOwn(previous) &&
              isOwn(current) &&
              switch ((previous.order?.payment, current.order?.payment)) {
                (
                  TransferPayment(method: final was),
                  TransferPayment(method: final now),
                ) =>
                  was != now,
                _ => false,
              },
          listener: _onMethodChanged,
        ),
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (previous, current) =>
              current.end != null && (previous.end == null || !isOwn(previous)),
          listener: _onEnded,
        ),
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (previous, current) =>
              isOwn(current) &&
              current.notice != null &&
              current.notice != previous.notice,
          listener: _onNotice,
        ),
        BlocListener<TransferActionBloc, TransferActionState>(
          listener: _onActionEnded,
        ),
        BlocListener<ConnectivityBloc, ConnectivityState>(
          listenWhen: (previous, current) =>
              _isOnline(previous) != _isOnline(current),
          listener: _onConnectionChanged,
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (previous, current) => previous.notice != current.notice,
          listener: _onCartNotice,
        ),
      ],
      child: _BackGuard(
        orderId: orderId,
        onBack: _onBack,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: _AppBar(orderId: orderId),
          body: BlocSelector<WaitingTransferBloc, WaitingTransferState, _Body>(
            selector: (state) => _bodyOf(state, orderId),
            builder: (context, body) => switch (body) {
              _Body.loading => const _Loading(),
              _Body.offline => const _Offline(),
              _Body.failed => _LoadFailed(
                onRetry: () => _transfer.add(TransferFollowed(orderId)),
              ),
              _Body.waiting => _Waiting(
                accountPhone: widget.accountPhone,
                sender: _sender,
                senderFocus: _senderFocus,
                senderKey: _senderKey,
                senderError: _senderError,
                clock: widget.clock,
                onOpenInstapay: _openInstapay,
                onGallery: () => _askPicture(ReceiptSource.gallery),
                onCamera: () => _askPicture(ReceiptSource.camera),
                onRetry: () => _transfer.add(const TransferUploadRetried()),
                onChooseAgain: _chooseAgain,
                onOpenSettings: _openSettings,
                onSenderChanged: _onSenderChanged,
                onChangeMethod: _changeMethod,
                onSend: _send,
              ),
              _Body.holdOver => _HoldOver(
                onBackToCart: () => _leave(widget.onCart),
                onAddToCart: _addToCart,
                onHome: () => _leave(widget.onHome),
                onCall: _call,
              ),
            },
          ),
        ),
      ),
    );
  }

  static _Body _bodyOf(WaitingTransferState state, String orderId) {
    if (state.orderId != orderId) return _Body.loading;
    return switch ((state.end, state.load, state.order?.payment)) {
      (TransferHoldOver(), _, _) => _Body.holdOver,
      // The page leaves: nothing more to show.
      (TransferSettled() || TransferDropped(), _, _) => _Body.loading,
      (null, TransferLoad.offline, _) => _Body.offline,
      (null, TransferLoad.failed, _) => _Body.failed,
      (null, TransferLoad.ready, TransferPayment()) => _Body.waiting,
      (null, TransferLoad.loading || TransferLoad.ready, _) => _Body.loading,
    };
  }
}

/// Back goes through [onBack] while the order waits for its transfer, and
/// leaves the page with no sheet otherwise (X26).
class _BackGuard extends StatelessWidget {
  const _BackGuard({
    required this.orderId,
    required this.onBack,
    required this.child,
  });

  final String orderId;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isWaiting = context.select(
      (WaitingTransferBloc bloc) =>
          _TransferPageState._bodyOf(bloc.state, orderId) == _Body.waiting,
    );
    return PopScope(
      canPop: !isWaiting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: child,
    );
  }
}

/// «الدفع عبر Vodafone Cash», or InstaPay, once the order is here.
class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AppBar({required this.orderId});

  final String orderId;

  @override
  Size get preferredSize => const Size.fromHeight(HikaAppBar.height);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final method = context.select(
      (WaitingTransferBloc bloc) => switch (bloc.state) {
        WaitingTransferState(
          orderId: final id,
          order: Order(payment: TransferPayment(:final method)),
        )
            when id == orderId =>
          method,
        _ => null,
      },
    );
    return HikaAppBar(
      title: switch (method) {
        PaymentMethod.vodafoneCash => l10n.transferTitle(l10n.payVodafone),
        PaymentMethod.instapay => l10n.transferTitle(l10n.payInstapay),
        PaymentMethod.cash || null => null,
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  // Design value of the app's small spinners.
  static const _size = 28.0;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: AppLocalizations.of(context).loadingLabel,
      child: HikaSpinner(size: _size, color: context.colors.primary),
    ),
  );
}

/// «تعذر تحميل الطلب» with «إعادة المحاولة» (P4).
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(HikaSpacing.screenMargin),
      children: [
        InlineErrorBlock(
          message: AppLocalizations.of(context).transferLoadFailed,
          onRetry: onRetry,
        ),
      ],
    );
  }
}

/// «لا يوجد اتصال بالإنترنت» with no button: the order is still followed, so
/// it shows by itself once the connection is back (user, 2026-12-24).
class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(HikaSpacing.screenMargin),
      children: [
        InlineAlert(
          tone: InlineAlertTone.neutral,
          icon: HikaIcons.offline,
          title: AppLocalizations.of(context).offlineTitle,
        ),
      ],
    );
  }
}

/// The parts of the page while the order waits, with the fixed button.
class _Waiting extends StatelessWidget {
  const _Waiting({
    required this.accountPhone,
    required this.sender,
    required this.senderFocus,
    required this.senderKey,
    required this.senderError,
    required this.clock,
    required this.onOpenInstapay,
    required this.onGallery,
    required this.onCamera,
    required this.onRetry,
    required this.onChooseAgain,
    required this.onOpenSettings,
    required this.onSenderChanged,
    required this.onChangeMethod,
    required this.onSend,
  });

  final String? accountPhone;
  final TextEditingController sender;
  final FocusNode senderFocus;
  final GlobalKey senderKey;
  final ValueNotifier<SenderError?> senderError;
  final DateTime Function() clock;
  final VoidCallback onOpenInstapay;
  final VoidCallback onGallery;
  final VoidCallback onCamera;
  final VoidCallback onRetry;
  final VoidCallback onChooseAgain;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onSenderChanged;
  final VoidCallback onChangeMethod;
  final VoidCallback onSend;

  // Design values: the space above the strip, the sender and the change
  // link, and under the last part.
  static const _stripTop = HikaSpacing.sm;
  static const _senderTop = 20.0;
  static const _changeTop = HikaSpacing.md;
  static const _bottom = HikaSpacing.xl;

  static const _side = EdgeInsets.symmetric(
    horizontal: HikaSpacing.screenMargin,
  );

  @override
  Widget build(BuildContext context) {
    final waiting = context.select(
      (WaitingTransferBloc bloc) => _orderOf(bloc.state),
    );
    // Gone for a frame while the page shows something else.
    if (waiting == null) return const SizedBox.shrink();
    final (:order, :payment) = waiting;
    final isSending = context.select(
      (TransferActionBloc bloc) => _isSending(bloc.state),
    );
    // Only the receipt part reads the picture itself: an upload step does
    // not build the rest of the page again.
    final isUploading = context.select(
      (WaitingTransferBloc bloc) => bloc.state.receipt is ReceiptUploading,
    );
    final isUploaded = context.select(
      (WaitingTransferBloc bloc) => bloc.state.receipt is ReceiptUploaded,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: _stripTop, bottom: _bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: _side,
                  child: HoldStrip(
                    orderNumber: order.number,
                    holdUntil: payment.holdUntil,
                    uploadsInExtendedHold:
                        payment.isHoldExtended && isUploading,
                    clock: clock,
                  ),
                ),
                Padding(
                  padding: _side,
                  child: TransferAccountPart(
                    amount: order.total,
                    account: payment.account,
                    onOpenInstapay: onOpenInstapay,
                  ),
                ),
                Padding(
                  padding: _side,
                  child:
                      BlocSelector<
                        WaitingTransferBloc,
                        WaitingTransferState,
                        ReceiptState
                      >(
                        selector: (state) => state.receipt,
                        builder: (context, receipt) => ReceiptPart(
                          receipt: receipt,
                          locked: isSending,
                          onGallery: onGallery,
                          onCamera: onCamera,
                          onRetry: onRetry,
                          onChooseAgain: onChooseAgain,
                          onOpenSettings: onOpenSettings,
                        ),
                      ),
                ),
                const SizedBox(height: _senderTop),
                Padding(
                  key: senderKey,
                  padding: _side,
                  child: IgnorePointer(
                    ignoring: isSending,
                    child: _Sender(
                      // A new field for the other method: the number and
                      // the name do not share their state.
                      key: ValueKey(payment.method),
                      method: payment.method,
                      accountPhone: accountPhone,
                      controller: sender,
                      focusNode: senderFocus,
                      error: senderError,
                      onChanged: onSenderChanged,
                    ),
                  ),
                ),
                // Not while the receipt is sent (`M5-18-Sending`).
                if (!isSending) ...[
                  const SizedBox(height: _changeTop),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      // The label lines up with the parts, the button keeps
                      // its padding.
                      padding: const EdgeInsetsDirectional.only(
                        start: HikaSpacing.screenMargin - HikaSpacing.md,
                      ),
                      child: HikaLinkButton(
                        label: AppLocalizations.of(context)
                            .transferChangeMethod,
                        onPressed: onChangeMethod,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        TransferFooter(
          amount: order.total,
          isPictureUploaded: isUploaded,
          isSending: isSending,
          onSend: onSend,
        ),
      ],
    );
  }

  /// Null when the order is not there with a transfer payment.
  static ({Order order, TransferPayment payment})? _orderOf(
    WaitingTransferState state,
  ) => switch (state.order) {
    final order? => switch (order.payment) {
      final TransferPayment payment => (order: order, payment: payment),
      CashPayment() => null,
    },
    null => null,
  };
}

/// The number for Vodafone Cash with its [error], the name for InstaPay.
class _Sender extends StatelessWidget {
  const _Sender({
    required this.method,
    required this.accountPhone,
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.onChanged,
    super.key,
  });

  final PaymentMethod method;
  final String? accountPhone;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueNotifier<SenderError?> error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => switch (method) {
    PaymentMethod.instapay => SenderField.name(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
    ),
    PaymentMethod.vodafoneCash ||
    PaymentMethod.cash => ValueListenableBuilder<SenderError?>(
      valueListenable: error,
      builder: (context, error, _) => SenderField.number(
        controller: controller,
        focusNode: focusNode,
        accountPhone: accountPhone,
        error: error,
        onChanged: onChanged,
      ),
    ),
  };
}

/// The view of the hold that ended, with the restaurant phone.
class _HoldOver extends StatelessWidget {
  const _HoldOver({
    required this.onBackToCart,
    required this.onAddToCart,
    required this.onHome,
    required this.onCall,
  });

  final VoidCallback onBackToCart;
  final VoidCallback onAddToCart;
  final VoidCallback onHome;
  final ValueChanged<String?> onCall;

  @override
  Widget build(BuildContext context) {
    final items = context.select(
      (WaitingTransferBloc bloc) => switch (bloc.state.end) {
        TransferHoldOver(:final items) => items,
        // Only built once the hold is over.
        _ => HoldOverItems.pending,
      },
    );
    final phone = context.select(
      (AppConfigBloc bloc) => switch (bloc.state) {
        AppConfigLoaded(:final config) => config.restaurantPhone,
        AppConfigInitial() || AppConfigLoading() || AppConfigError() => null,
      },
    );
    return HoldOverView(
      items: items,
      restaurantPhone: phone,
      onBackToCart: onBackToCart,
      onAddToCart: onAddToCart,
      onHome: onHome,
      onCall: () => onCall(phone),
    );
  }
}

/// «تغيير الصورة» and «اختيار صورة أخرى»: «من المعرض» and «الكاميرا», as in
/// the empty box. Pops the chosen source.
class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  // Design value of the transfer sheets: the gap under the handle.
  static const _top = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.lg,
        _top,
        HikaSpacing.lg,
        HikaSpacing.lg,
      ),
      child: Row(
        spacing: HikaSpacing.sm,
        children: [
          Expanded(
            child: HikaButton.secondary(
              label: l10n.receiptGallery,
              icon: HikaIcons.gallery,
              onPressed: () =>
                  closeTransferSheet(context, ReceiptSource.gallery),
            ),
          ),
          Expanded(
            child: HikaButton.secondary(
              label: l10n.receiptCamera,
              icon: HikaIcons.camera,
              onPressed: () =>
                  closeTransferSheet(context, ReceiptSource.camera),
            ),
          ),
        ],
      ),
    );
  }
}
