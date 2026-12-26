import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/dial_phone.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_segmented.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../address/domain/entities/delivery_place.dart';
import '../../../address/presentation/bloc/addresses_bloc.dart';
import '../../../address/presentation/bloc/delivery_place_bloc.dart';
import '../../../address/presentation/widgets/place_sheet.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../cart/domain/entities/cart_bill.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_menu_bloc.dart';
import '../../../cart/presentation/bloc/cart_page_bloc.dart';
import '../../../connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../../orders/presentation/bloc/transfer_action_bloc.dart';
import '../../../orders/presentation/bloc/waiting_transfer_bloc.dart';
import '../../../orders/presentation/widgets/waiting_transfer_sheet.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/order_change.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/utils/draft_rules.dart';
import '../bloc/checkout_bloc.dart';
import '../bloc/order_send_bloc.dart';
import '../widgets/checkout_address_part.dart';
import '../widgets/checkout_branch_part.dart';
import '../widgets/checkout_footer.dart';
import '../widgets/checkout_payment_part.dart';
import '../widgets/checkout_phone_part.dart';
import '../widgets/checkout_summary.dart';
import '../widgets/checkout_time_part.dart';
import '../widgets/phone_sheet.dart';
import '../widgets/time_sheet.dart';

/// What the cart's bloc says about its bill, for the [CheckoutBloc]. The route
/// uses it for the start values, the page for every change after.
///
/// No bill and no check on its way is a bill that will not come, so it shows as
/// failed with its retry. So does a code that could not be checked: the bill has
/// no discount.
CartBillView cartBillViewOf(CartPageState state) => (
  cart: state.cart,
  useBalance: state.useBalance,
  bill: switch (state.bill) {
    final preview? => FullBill(preview: preview),
    null => null,
  },
  load: switch (state) {
    CartPageState(isChecking: true) => CheckoutLoad.loading,
    CartPageState(bill: null) ||
    CartPageState(codeCheck: CodeCheck.failed) => CheckoutLoad.failed,
    CartPageState() => CheckoutLoad.ready,
  },
);

/// The live area of a place, for the [CheckoutBloc]. The route uses it for the
/// start values, the page for every change after.
CheckoutArea liveAreaOf(PlaceArea area) => switch (area) {
  AreaFound(:final area) => (area: area, isPending: false),
  AreaPending() => (area: null, isPending: true),
  NoArea() || AreaMissing() => (area: null, isPending: false),
};

/// Not known yet counts as online: the call itself will tell.
bool _isOnline(ConnectivityState state) => state is! ConnectivityOffline;

/// What the page needs to send a transfer order (08). [onTransfer] opens the
/// transfer page of the order [orderId] in place of this one (X30).
/// [newTransferAction] makes the bloc of the sheet of an order that waits for
/// its transfer, closed with the sheet (X31).
typedef CheckoutTransferWay = ({
  void Function(String orderId) onTransfer,
  TransferActionBloc Function() newTransferAction,
});

/// Where the account of the page stands (Q6).
enum _Account {
  /// Signed in: the page goes on.
  own,

  /// The session was lost, or the account is in its phone step: the page
  /// waits with everything on it, and nothing reaches the bloc.
  away,

  /// Another account, or signed out by the customer: the page goes home
  /// once it is the top one.
  gone,
}

/// The checkout page (design `M5-16-Checkout`): «إتمام الطلب» over the method
/// switch, the address or the branch, the time, the phone, the payment and
/// the summary, with the fixed button under them.
///
/// Everything shown comes from the [CheckoutBloc]; the page sends it what
/// the [DeliveryPlaceBloc], the [CartPageBloc] and the [ConnectivityBloc] say,
/// and opens the sheets and pages its outcomes ask for. The names of the
/// lines come from the [CartMenuBloc], the branch from the [AppConfigBloc],
/// whether there are saved addresses from the [AddressesBloc]. All of them
/// come from the context; `CheckoutStarted` is sent by the route, and the
/// config, which the times are worked out from, by the page right after it.
/// The page reads the config again after a time the server refused (plan 11
/// B12), and from the retry of the times (B13).
///
/// A confirmed cash order goes to the app's [OrderSendBloc] (Z1), and the
/// page follows its answer: locked with back off while it is sent, locked
/// with back on while the app checks (P2); a `changed` answer goes to the
/// [CheckoutBloc] and the page scrolls to its first alert (Z12); a refusal
/// opens what it asks for (Z19-Z21).
///
/// [uid] is the account the page opened for. While the session is lost the
/// page stays with everything on it and nothing reaches the bloc; the same
/// account back goes on, another one or a sign-out by the customer goes home
/// (Q6, from the app [AuthBloc]).
///
/// A transfer order goes the same way, with its [transfer] way (08): an
/// order of the account that is known to wait for its transfer, in
/// the app's [WaitingTransferBloc], opens its sheet with no call (P3), and so
/// does the refusal of the server that names one, which the app then
/// follows. «متابعة الدفع» opens that order (X30); «إلغاء الطلب السابق» prices
/// the bill again, and the customer taps once more (X31). An order that
/// arrived and is a transfer, or may be one, opens its transfer page (X6).
///
/// [launcher] opens the map and calls the branch. [onPlaced] opens the
/// confirmation page of the order [id] in place of this one, with its
/// [number] when it is known. [onPhoneStep] opens the phone step of the
/// account when it has no phone yet (Q21, Z19), and ends when it closes: the
/// account phone is then asked again.
class CheckoutPage extends StatelessWidget {
  const CheckoutPage({
    required this.uid,
    required this.launcher,
    required this.onPlaced,
    required this.onPhoneStep,
    required this.transfer,
    super.key,
  });

  final String uid;
  final UrlLauncherService launcher;
  final void Function(String id, int? number) onPlaced;
  final Future<void> Function() onPhoneStep;
  final CheckoutTransferWay transfer;

  @override
  Widget build(BuildContext context) => _PageLife(
    uid: uid,
    launcher: launcher,
    onPlaced: onPlaced,
    onPhoneStep: onPhoneStep,
    transfer: transfer,
    child: _BackGuard(
      child: Scaffold(
        appBar: HikaAppBar(title: AppLocalizations.of(context).cartCheckout),
        body: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Parts()),
            _Footer(),
          ],
        ),
      ),
    ),
  );
}

/// Whether the order of the page is on its way, or the app checks whether it
/// arrived: the page takes no tap then (Z1, P2).
bool _isLocked(OrderSendState state) =>
    state is OrderSending || state is OrderSendChecking;

/// Back does nothing while the order is being sent: a customer who leaves
/// then would believe it was stopped (P2). From the check on the app goes on
/// by itself, and back works.
class _BackGuard extends StatelessWidget {
  const _BackGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isSending = context.select(
      (OrderSendBloc bloc) => bloc.state is OrderSending,
    );
    return PopScope(canPop: !isSending, child: child);
  }
}

/// Forwards what the other blocs say to the [CheckoutBloc], answers its
/// outcomes, and opens the sheets and pages of the page. Says a changed
/// delivery fee once the customer can see it: on delivery, not while the page
/// is hidden or under a sheet (Q2). Asks for the times again when the app
/// comes back (Q4). Follows the account of the page (Q6): nothing is
/// forwarded while it is away, but the config, which is of no account. Sends
/// the order, and follows its answer.
class _PageLife extends StatefulWidget {
  const _PageLife({
    required this.uid,
    required this.launcher,
    required this.onPlaced,
    required this.onPhoneStep,
    required this.transfer,
    required this.child,
  });

  final String uid;
  final UrlLauncherService launcher;
  final void Function(String id, int? number) onPlaced;
  final Future<void> Function() onPhoneStep;
  final CheckoutTransferWay transfer;
  final Widget child;

  static _PageLifeState of(BuildContext context) =>
      context.findAncestorStateOfType<_PageLifeState>()!;

  @override
  State<_PageLife> createState() => _PageLifeState();
}

class _PageLifeState extends State<_PageLife> {
  /// The longest the times wait for the config that is read again: after it
  /// the page goes on with what the phone knows.
  static const _configLimit = Duration(seconds: 10);

  // Kept: `dispose` cannot read them from the context.
  late final CheckoutBloc _bloc;
  late final CartPageBloc _cartPageBloc;
  late final OrderSendBloc _sendBloc;
  late final AppLifecycleListener _lifecycle;

  /// The parts, to scroll to the mark of the address (Q10) and to the first
  /// alert of an answer (Z12, P3).
  final _addressKey = GlobalKey();
  final _timeKey = GlobalKey();
  final _paymentKey = GlobalKey();
  final _summaryKey = GlobalKey();

  /// A `changed` answer came: its first alert is shown once the times are
  /// there (Z17).
  bool _isRevealingChanges = false;

  bool _visible = false;

  /// A sheet or a page of this page is open over it. The page still counts
  /// as visible. A second tap while one is open opens nothing.
  bool _isOver = false;

  _Account _account = _Account.own;

  /// Where the page goes once it is the top one, null while it stays. The
  /// first way out wins.
  VoidCallback? _exit;

  /// [_exit] is on its way: asked once.
  bool _isLeaving = false;

  /// The bloc of the waiting order sheet while it is open: it is told the
  /// connection.
  TransferActionBloc? _transferAction;

  /// The account of the page is signed in: what the other blocs say is for
  /// it.
  bool get _hasAccount => _account == _Account.own;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<CheckoutBloc>();
    _sendConfig(context.read<AppConfigBloc>().state);
    _cartPageBloc = context.read<CartPageBloc>();
    _sendBloc = context.read<OrderSendBloc>()..add(const OrderSendOpened());
    // `onShow`, not `onResume`: a system dialog over the app is not a return.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_hasAccount) _bloc.add(const CheckoutTimesAsked());
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read every time: it is a dependency, so a page that closes over this
    // one comes back here.
    final isCurrent = ModalRoute.isCurrentOf(context) == true;
    if (isCurrent) _leaveWhenTop();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    // A fee that changed while the page was hidden is said once the page is
    // on the screen again.
    if (visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tellFeeChange();
      });
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // An order on its way goes on: its answer is the app's now (P2).
    _sendBloc.add(const OrderSendLeft());
    super.dispose();
  }

  /// Waits for the check that runs to end, as its answer can be another fee,
  /// and for a bill, so the total on the screen says the same fee. Only on
  /// delivery: on pickup the fee is not on the screen.
  void _tellFeeChange() {
    final CartPageState(:isChecking, :bill, :feeChange) = _cartPageBloc.state;
    if (!_hasAccount ||
        feeChange == null ||
        isChecking ||
        bill == null ||
        _bloc.state.draft.method != CheckoutMethod.delivery ||
        !_visible ||
        _isOver) {
      return;
    }
    // The shell just said that the place picked with this fee is not saved.
    // This snackbar would replace it, and the bill shows the fee anyway.
    if (context.read<DeliveryPlaceBloc>().state.notice == null) {
      final l10n = AppLocalizations.of(context);
      showHikaSnackbar(context, l10n.cartFeeChanged(l10n.money(feeChange.to)));
    }
    _cartPageBloc.add(const CartFeeChangeSeen());
  }

  /// Runs [open], which shows a sheet or a page over this one and ends when
  /// it is closed. Null when one is open already.
  Future<T?> _openOver<T>(Future<T?> Function() open) async {
    if (_isOver) return null;
    _isOver = true;
    try {
      return await open();
    } finally {
      _isOver = false;
      if (mounted) _tellFeeChange();
    }
  }

  void _onPlaceChanged(BuildContext context, DeliveryPlaceState state) {
    if (!_hasAccount) return;
    _bloc.add(
      CheckoutPlaceChanged(place: state.place, area: liveAreaOf(state.area)),
    );
  }

  void _sendConfig(AppConfigState state) => _bloc.add(switch (state) {
    AppConfigInitial() || AppConfigLoading() => const CheckoutConfigAsked(),
    AppConfigLoaded(:final config) => CheckoutConfigChanged(config),
    AppConfigError() => const CheckoutConfigChanged(null),
  });

  void _onCartBillChanged(BuildContext context, CartPageState state) {
    if (!_hasAccount) return;
    _bloc.add(CheckoutCartBillChanged(cartBillViewOf(state)));
  }

  void _onConnectionChanged(BuildContext context, ConnectivityState state) {
    _transferAction?.add(TransferActionOnlineChanged(_isOnline(state)));
    if (!_hasAccount) return;
    _bloc.add(CheckoutOnlineChanged(_isOnline(state)));
  }

  /// The account of the page: lost → the page waits (Q6) · back → the times
  /// are asked again quietly, and its cart bill once the cart is back
  /// ([_onCartAccountChanged]); its place comes through [_onPlaceChanged]
  /// as soon as it is loaded again · another one, or signed out by the
  /// customer → home. A lost session that the shell marked as seen is a
  /// plain guest: only a guest that comes while the account was here is a
  /// sign-out.
  void _onAuthChanged(BuildContext context, AuthState state) {
    if (_account == _Account.gone) return;
    switch (state) {
      case AuthSignedIn(:final user) when user.uid == widget.uid:
        if (_account == _Account.away) {
          _account = _Account.own;
          _bloc.add(const CheckoutTimesAsked());
        }
      case AuthNeedsPhone(:final user) when user.uid == widget.uid:
        _account = _Account.away;
      case AuthGuest(sessionLost: true):
        _account = _Account.away;
      case AuthGuest():
        if (_account == _Account.own) _leaveToHome();
      case AuthSignedIn() || AuthNeedsPhone():
        _leaveToHome();
      case AuthUnknown():
        break;
    }
  }

  /// The cart of the account is back after a lost session: the cart's bloc
  /// was reset in between, and the cart tab is hidden under this page, so
  /// the bill is asked for from here.
  void _onCartAccountChanged(BuildContext context, CartState state) {
    if (!_hasAccount || state.uid != widget.uid) return;
    _cartPageBloc.add(
      CartPageOpened(
        uid: state.uid,
        cart: state.cart,
        online: _isOnline(context.read<ConnectivityBloc>().state),
      ),
    );
  }

  void _leaveToHome() {
    _account = _Account.gone;
    _leave(_goHome);
  }

  void _goHome() => context.goNamed(AppRoutes.homeName);

  /// Leaves the page by [go] once it is the top one: nothing is opened over
  /// Auth, Phone or a sheet, as a `go()` there would leave the account gate
  /// set for ever (known issue auth 08 #2). The first way out wins.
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

  /// The cart was emptied, and not by an order this page decided on: there
  /// is nothing to check out (`OrderSendArrived` decides first). A cart that
  /// could not be read, or of another account, says nothing.
  void _onCartChanged(BuildContext context, CartState state) {
    if (!_hasAccount ||
        state.uid != widget.uid ||
        state.loadFailed ||
        !state.cart.isEmpty) {
      return;
    }
    _leave(_goHome);
  }

  /// A choice of the customer: the answer about the page as it was goes
  /// (Z3).
  void choose(CheckoutEvent event) {
    _bloc.add(event);
    _sendBloc.add(const OrderSendDismissed());
  }

  /// A tap on the button. While the account is away it asks for it first
  /// (Q6): the same one back → the tap goes on, else nothing.
  Future<void> confirm() async {
    if (!_hasAccount) {
      final signedIn = await _openOver(
        () => requireAccount(context, AuthReason.general),
      );
      if (signedIn != true || !mounted || !_hasAccount) return;
    }
    _bloc.add(const CheckoutConfirmTapped());
  }

  void _onOutcome(BuildContext context, CheckoutState state) {
    final l10n = AppLocalizations.of(context);
    switch (state.outcome?.kind) {
      case CheckoutOutcome.addressMissing:
        unawaited(_revealAddress());
      case CheckoutOutcome.choosePlace:
        unawaited(pickPlace());
      case CheckoutOutcome.chooseTime:
        unawaited(openTimeSheet());
      case CheckoutOutcome.timeLost:
        unawaited(_revealAtTop(_timeKey));
      case CheckoutOutcome.addPhone:
        unawaited(addPhone());
      case CheckoutOutcome.retryTimes:
        unawaited(readConfigAgain());
      case CheckoutOutcome.retryCartBill:
        unawaited(_retryCartBillForTap());
      case CheckoutOutcome.offline:
        _showOffline();
      case CheckoutOutcome.failed:
        showHikaSnackbar(
          context,
          state.times == CheckoutLoad.failed
              ? l10n.checkoutTimesFailed
              : l10n.cartPriceErrorTitle,
          tone: HikaSnackbarTone.error,
        );
      case CheckoutOutcome.confirmed:
        _send(state);
      case null:
        break;
    }
  }

  /// The order goes out (Z1). A transfer while an order of the account is
  /// known to wait for its own opens the sheet of that order, with no call
  /// (P3). The bloc confirms only with the times and a full bill, so the
  /// other case never comes.
  void _send(CheckoutState state) {
    if (state.draft.payment != PaymentMethod.cash) {
      if (_waitingOrderId case final orderId?) {
        unawaited(_openWaitingSheet(orderId));
        return;
      }
    }
    if (state case CheckoutState(
      bill: FullBill(:final preview),
      :final options?,
    )) {
      _sendBloc.add(
        OrderSendRequested(
          uid: widget.uid,
          cart: state.cart,
          preview: preview,
          draft: state.draft,
          options: options,
        ),
      );
    }
  }

  /// What the app says about the order of the page. Nothing while the
  /// account is away: the app forgets the order of an account that went.
  void _onSendChanged(BuildContext context, OrderSendState state) {
    if (!_hasAccount) return;
    switch (state) {
      case OrderSendRejected(reason: OrderRejection.offline):
        _showOffline();
      case OrderSendRejected(reason: OrderRejection.failed):
        final l10n = AppLocalizations.of(context);
        showHikaSnackbar(
          context,
          l10n.orderSendFailed,
          actionLabel: l10n.retry,
          onAction: _retryConfirm,
        );
      case OrderSendChanged(:final request, :final answer):
        _onAnswer(request, answer);
      case OrderSendRefused(:final refusal):
        _onRefused(refusal);
      case OrderSendArrived():
        _onArrived(state);
      // The alert over the bill says it: it is shown as drawn (P3).
      case OrderSendChecking() || OrderSendUnknown() || OrderSendMissing():
        unawaited(_revealAtTop(_summaryKey));
      case OrderSendIdle() || OrderSending():
        break;
    }
  }

  /// Nothing was made, and the server priced the order again (Z12, Z16): the
  /// page shows the answer, the cart prices again on its next visit (Z18),
  /// and the fee the cart knew is told by the answer. A refused time can mean
  /// closed by hand, which only a new config tells: it is read once (B12).
  void _onAnswer(OrderRequest request, OrderChanged answer) {
    _bloc.add(CheckoutAnswerReceived(request: request, answer: answer));
    _cartPageBloc
      ..add(const CartBillOutdated())
      ..add(const CartFeeChangeSeen());
    _isRevealingChanges = true;
    if (answer.time != null) unawaited(readConfigAgain());
  }

  /// The first alert of the answer, once the times are there (Z12, Z17): the
  /// page never shows a time that is gone.
  void _revealChanges(BuildContext context, CheckoutState state) {
    if (!_isRevealingChanges ||
        state.changes.isEmpty ||
        state.times == CheckoutLoad.loading) {
      return;
    }
    _isRevealingChanges = false;
    unawaited(_revealAtTop(_partOf(state.changes.first)));
  }

  /// The part that tells [change] (00 § 10, Z14, Z15).
  GlobalKey _partOf(OrderChange change) => switch (change) {
    AreaClosedNow() || AreaGone() || FeeByPhoneNow() => _addressKey,
    TimeLost() => _timeKey,
    TransferLost() => _paymentKey,
    PriceChanged() ||
    LineOut() ||
    MealPartOut() ||
    LineGone() ||
    FeeChanged() ||
    CodeLost() ||
    DiscountChanged() ||
    BalanceChanged() => _summaryKey,
  };

  /// Nothing was made, for a reason the page acts on (Z19-Z21). The cart
  /// stays.
  void _onRefused(OrderRefusal refusal) {
    switch (refusal) {
      // The customer taps again after it: no second order by itself.
      case ProfileMissing():
        unawaited(_openPhoneStep());
      case UnderMaintenance():
        unawaited(_openGate(AppRoutes.maintenanceName));
      case UpdateNeeded():
        unawaited(_openGate(AppRoutes.forceUpdateName));
      case AddressGone():
        showHikaSnackbar(context, AppLocalizations.of(context).addressGone);
        unawaited(pickPlace());
      // The app follows it from now on, so the next tap knows it (P3).
      case TransferWaiting(:final orderId):
        context.read<WaitingTransferBloc>().add(TransferFollowed(orderId));
        unawaited(_openWaitingSheet(orderId));
    }
  }

  /// The order of the account known to wait for its transfer, null when
  /// none is. An order whose read failed does not count: the server tells.
  String? get _waitingOrderId {
    final WaitingTransferState(:uid, :orderId, :end, :load) = context
        .read<WaitingTransferBloc>()
        .state;
    if (uid != widget.uid || end != null || load == TransferLoad.failed) {
      return null;
    }
    return orderId;
  }

  /// The sheet of the order [orderId] that waits for its transfer (X30,
  /// X31). Closed with no choice → nothing is sent.
  Future<void> _openWaitingSheet(String orderId) async {
    final transfer = widget.transfer;
    final choice = await _openOver(() async {
      final online = _isOnline(context.read<ConnectivityBloc>().state);
      final action = _transferAction = transfer.newTransferAction()
        ..add(TransferActionOnlineChanged(online));
      try {
        return await showWaitingTransferSheet(
          context,
          bloc: action,
          orderId: orderId,
        );
      } finally {
        _transferAction = null;
        await action.close();
      }
    });
    if (!mounted) return;
    switch (choice) {
      case WaitingTransferChoice.continuePayment:
        _leave(() => transfer.onTransfer(orderId));
      case WaitingTransferChoice.cancelled:
        _onEarlierCancelled();
      case null:
        break;
    }
  }

  /// The earlier order was cancelled: its balance and its code are back, so
  /// every bill is priced again (X31). Nothing is sent: the customer taps
  /// again on the total they see.
  void _onEarlierCancelled() {
    _cartPageBloc.add(const CartBillOutdated());
    switch (_bloc.state.draft.method) {
      case CheckoutMethod.delivery:
        retryCartBill();
      case CheckoutMethod.pickup:
        _bloc.add(const CheckoutBillOutdated());
    }
    showHikaSnackbar(
      context,
      AppLocalizations.of(context).transferCancelOldDone,
    );
  }

  /// Maintenance or an old version (Z20): the config is read again first, so
  /// its page tells what the config says now.
  Future<void> _openGate(String routeName) async {
    await _refreshConfig();
    if (mounted) _leave(() => context.goNamed(routeName));
  }

  Future<void> _refreshConfig() {
    final done = Completer<void>();
    context.read<AppConfigBloc>().add(AppConfigRefreshed(done: done));
    return done.future;
  }

  /// One new read of the config, with the times hidden until it ends. A read
  /// that failed changes nothing: the times are worked out from the last one.
  Future<void> readConfigAgain() async {
    _bloc.add(const CheckoutConfigAsked());
    await _refreshConfig().timeout(_configLimit, onTimeout: () {});
    if (mounted) _sendConfig(context.read<AppConfigBloc>().state);
  }

  /// Decided as it comes: the cart the order took is still here → the
  /// confirmation page in place of this one, or the transfer page for a
  /// transfer; another cart → the shell tells it, and the customer taps again
  /// for this one (Z9). An order that the page did not watch is the shell's
  /// too. An order found by a check that the app did not send in this run may
  /// be a transfer: its transfer page tells by the order itself (X1, X6).
  void _onArrived(OrderSendArrived arrived) {
    final OrderSendArrived(:sent, :number, :isWatched, :isTransfer) = arrived;
    if (!isWatched || !sent.isStillIn(context.read<CartBloc>().state.cart)) {
      return;
    }
    if (isTransfer != false) {
      _leave(() => widget.transfer.onTransfer(sent.id));
      return;
    }
    _leave(() => widget.onPlaced(sent.id, number));
  }

  /// «لا يوجد اتصال بالإنترنت», whose retry taps the button again.
  void _showOffline() {
    final l10n = AppLocalizations.of(context);
    showHikaSnackbar(
      context,
      l10n.offlineTitle,
      actionLabel: l10n.retry,
      onAction: _retryConfirm,
    );
  }

  /// Goes the way of the button: while the account is away it is asked for
  /// first, and nothing reaches the bloc (Q6).
  void _retryConfirm() {
    // The snackbar stays for a moment after the page is left.
    if (mounted && _visible) unawaited(confirm());
  }

  /// A tap that found the delivery bill with no answer (Q25): the cart asks the
  /// server again, then the page says how that went. Offline it asks once the
  /// connection is back. A failed bill is always asked about again, so the page
  /// waits for that check to end; a check on its way is waited for as it is; any
  /// other bill says how it went as it is. A bill that arrives confirms nothing
  /// by itself: the customer taps again on the total they see.
  Future<void> _retryCartBillForTap() async {
    if (!_isOnline(context.read<ConnectivityBloc>().state)) {
      retryCartBill();
      _showOffline();
      return;
    }
    CartPageState current() => _cartPageBloc.state;
    bool isDone(CartPageState state) => !state.isChecking;
    final states = _cartPageBloc.stream;
    final checked = switch (current()) {
      CartPageState(isChecking: true) => states.firstWhere(
        isDone,
        orElse: current,
      ),
      CartPageState(codeCheck: CodeCheck.failed) =>
        states.skipWhile(isDone).firstWhere(isDone, orElse: current),
      CartPageState() => Future.value(current()),
    };
    retryCartBill();
    final state = await checked;
    // The page was left, the account went or the customer moved to pickup
    // meanwhile: the answer is not for the tap any more.
    if (!mounted ||
        !_hasAccount ||
        _bloc.state.draft.method != CheckoutMethod.delivery) {
      return;
    }
    if (cartBillViewOf(state).load == CheckoutLoad.failed) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).cartPriceErrorTitle,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  /// Scrolls [part] to the top of the screen, as the alerts are drawn (Z12,
  /// P3). Nothing when the part is not there.
  Future<void> _revealAtTop(GlobalKey part) async {
    // The alerts are not laid out yet.
    await WidgetsBinding.instance.endOfFrame;
    final context = part.currentContext;
    if (context == null || !context.mounted) return;
    await Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : HikaMotion.slowIn,
      curve: Curves.easeInOutCubic,
    );
  }

  /// Scrolls only as far as needed to show the whole address part, with its
  /// mark. Nothing on pickup: the part is not there.
  Future<void> _revealAddress() async {
    // The mark is not laid out yet.
    await WidgetsBinding.instance.endOfFrame;
    final part = _addressKey.currentContext;
    if (part == null || !part.mounted) return;
    final box = part.findRenderObject();
    box?.showOnScreen(
      // Some space to the bars.
      rect: box.paintBounds.inflate(HikaSpacing.sm),
      duration: MediaQuery.disableAnimationsOf(part)
          ? Duration.zero
          : HikaMotion.slowIn,
      curve: Curves.easeInOutCubic,
    );
  }

  /// The delivery bill is the cart's: the cart prices again (Q32).
  void retryCartBill() => _cartPageBloc.add(const CartPageRetried());

  /// Opens «التوصيل إلى» with the saved addresses (P2), then does what the
  /// customer chose there. With no saved address the form opens at once.
  Future<void> pickPlace() async {
    if (context.read<AddressesBloc>().state.addresses.isEmpty) {
      await addAddress();
      return;
    }
    final result = await _openOver(
      () => showPlaceSheet(context, offersAreaOnly: false),
    );
    if (!mounted) return;
    switch (result) {
      case PlaceAddressPicked(:final place):
        context.read<DeliveryPlaceBloc>().add(DeliveryPlaceChosen(place));
      case PlaceAddNew():
        await addAddress();
      // Not offered here: an order needs a full address.
      case PlaceAreaOnly() || null:
        break;
    }
  }

  /// Opens the form, which chooses the address it saves. With [area] the form
  /// opens with it filled in (Q9).
  Future<void> addAddress({AreaPlace? area}) =>
      _openOver(() => context.push<bool>(AppRoutes.address, extra: area));

  /// «إكمال العنوان»: the form with the chosen area filled in.
  Future<void> completeAddress() => addAddress(
    area: switch (context.read<DeliveryPlaceBloc>().state.place) {
      final AreaPlace place => place,
      NoPlace() || AddressPlace() => null,
    },
  );

  /// «وقت محدد»: the sheet, and the choice moves only after its button (Q15).
  /// On delivery with no area there are no times to choose from: the address
  /// card is marked and shown instead (Q10).
  Future<void> openTimeSheet() async {
    final draft = _bloc.state.draft;
    if (draft.method == CheckoutMethod.delivery && draft.place.areaId == null) {
      _bloc.add(const CheckoutSlotWithoutPlace());
      await _revealAddress();
      return;
    }
    if (_isOver) return;
    _bloc.add(const CheckoutTimesAsked());
    final slot = await _openOver(() => showTimeSheet(context, bloc: _bloc));
    if (slot != null && mounted) choose(CheckoutTimeChosen(SlotChoice(slot)));
  }

  /// A phone for this order (Q21): the phone step of the account when it has
  /// none yet, else the small sheet.
  Future<void> addPhone() async {
    if (_bloc.state.accountPhone is! AccountPhoneNone) {
      await openPhoneSheet();
      return;
    }
    await _openPhoneStep();
  }

  /// The phone step of the account, then its phone is asked again.
  Future<void> _openPhoneStep() async {
    if (_isOver) return;
    await _openOver(widget.onPhoneStep);
    if (mounted) _bloc.add(const CheckoutPhoneAsked());
  }

  /// The sheet, filled with the phone of the order (Q19, Q20).
  Future<void> openPhoneSheet() async {
    final CheckoutState(:draft, :accountPhone) = _bloc.state;
    final phone = await _openOver(
      () => showPhoneSheet(
        context,
        phone: draft.phone,
        accountPhone: switch (accountPhone) {
          AccountPhoneKnown(:final phone) => phone,
          AccountPhonePending() ||
          AccountPhoneNone() ||
          AccountPhoneUnknown() => null,
        },
      ),
    );
    if (phone != null && mounted) choose(CheckoutPhoneChosen(phone));
  }

  /// Opens the branch in a maps app, or says it could not (P4).
  Future<void> openMap() async {
    final result = await widget.launcher.openWebPage(_config?.branch?.mapsUrl);
    if (result is ApiFailure && mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).mapsOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  /// Calls the restaurant, or says it could not.
  Future<void> callBranch() =>
      dialPhone(context, widget.launcher, _config?.restaurantPhone ?? '');

  AppConfig? get _config => switch (context.read<AppConfigBloc>().state) {
    AppConfigLoaded(:final config) => config,
    AppConfigInitial() || AppConfigLoading() || AppConfigError() => null,
  };

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AuthBloc, AuthState>(listener: _onAuthChanged),
      BlocListener<CartBloc, CartState>(
        listenWhen: (prev, curr) => prev.uid != curr.uid,
        listener: _onCartAccountChanged,
      ),
      BlocListener<CartBloc, CartState>(
        listenWhen: (prev, curr) =>
            prev.uid != curr.uid || prev.cart.isEmpty != curr.cart.isEmpty,
        listener: _onCartChanged,
      ),
      BlocListener<DeliveryPlaceBloc, DeliveryPlaceState>(
        listenWhen: (prev, curr) =>
            prev.place != curr.place || prev.area != curr.area,
        listener: _onPlaceChanged,
      ),
      // Another address is a choice too (Z3).
      BlocListener<DeliveryPlaceBloc, DeliveryPlaceState>(
        listenWhen: (prev, curr) => prev.place != curr.place,
        listener: (_, _) => _sendBloc.add(const OrderSendDismissed()),
      ),
      BlocListener<AppConfigBloc, AppConfigState>(
        listener: (_, state) => _sendConfig(state),
      ),
      BlocListener<CartPageBloc, CartPageState>(
        listenWhen: (prev, curr) =>
            cartBillViewOf(prev) != cartBillViewOf(curr),
        listener: _onCartBillChanged,
      ),
      BlocListener<CartPageBloc, CartPageState>(
        listenWhen: (prev, curr) =>
            prev.feeChange != curr.feeChange ||
            prev.isChecking != curr.isChecking ||
            (prev.bill == null) != (curr.bill == null),
        listener: (_, _) => _tellFeeChange(),
      ),
      BlocListener<ConnectivityBloc, ConnectivityState>(
        listenWhen: (prev, curr) => _isOnline(prev) != _isOnline(curr),
        listener: _onConnectionChanged,
      ),
      BlocListener<CheckoutBloc, CheckoutState>(
        listenWhen: (prev, curr) => prev.outcome != curr.outcome,
        listener: _onOutcome,
      ),
      // Back on delivery, a fee that changed on pickup is said.
      BlocListener<CheckoutBloc, CheckoutState>(
        listenWhen: (prev, curr) => prev.draft.method != curr.draft.method,
        listener: (_, _) => _tellFeeChange(),
      ),
      BlocListener<CheckoutBloc, CheckoutState>(
        listenWhen: (prev, curr) =>
            prev.changes != curr.changes || prev.times != curr.times,
        listener: _revealChanges,
      ),
      BlocListener<OrderSendBloc, OrderSendState>(listener: _onSendChanged),
    ],
    child: widget.child,
  );
}

/// The scroll: the method switch, then the parts in the order of the design.
class _Parts extends StatelessWidget {
  const _Parts();

  @override
  Widget build(BuildContext context) {
    final life = _PageLife.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: HikaSpacing.xl),
      child: _Lock(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(AppLocalizations.of(context).checkoutMethod),
            const _MethodSwitch(),
            const _Place(),
            _Time(key: life._timeKey),
            const _Phone(),
            _Payment(key: life._paymentKey),
            _Summary(key: life._summaryKey),
          ],
        ),
      ),
    );
  }
}

/// The parts take no tap while the order is on its way or checked (Z1): the
/// page still scrolls.
class _Lock extends StatelessWidget {
  const _Lock({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLocked = context.select(
      (OrderSendBloc bloc) => _isLocked(bloc.state),
    );
    return IgnorePointer(ignoring: isLocked, child: child);
  }
}

class _MethodSwitch extends StatelessWidget {
  const _MethodSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final method = context.select(
      (CheckoutBloc bloc) => bloc.state.draft.method,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      child: HikaSegmented<CheckoutMethod>(
        segments: [
          HikaSegment(
            value: CheckoutMethod.delivery,
            label: l10n.checkoutDelivery,
            icon: HikaIcons.delivery,
          ),
          HikaSegment(
            value: CheckoutMethod.pickup,
            label: l10n.areaPickup,
            icon: HikaIcons.branch,
          ),
        ],
        selected: method,
        onChanged: (method) =>
            _PageLife.of(context).choose(CheckoutMethodChosen(method)),
      ),
    );
  }
}

/// The address on delivery, the branch on pickup.
class _Place extends StatelessWidget {
  const _Place();

  @override
  Widget build(BuildContext context) {
    final method = context.select(
      (CheckoutBloc bloc) => bloc.state.draft.method,
    );
    return switch (method) {
      CheckoutMethod.delivery => _Address(
        key: _PageLife.of(context)._addressKey,
      ),
      CheckoutMethod.pickup => const _Branch(),
    };
  }
}

class _Address extends StatelessWidget {
  const _Address({super.key});

  @override
  Widget build(BuildContext context) {
    final (:placeState, :isMissing) = context.select(
      (CheckoutBloc bloc) => (
        placeState: bloc.state.options?.place,
        isMissing: bloc.state.isAddressMissing,
      ),
    );
    final hasSavedAddresses = context.select(
      (AddressesBloc bloc) => bloc.state.addresses.isNotEmpty,
    );
    final life = _PageLife.of(context);
    return BlocBuilder<DeliveryPlaceBloc, DeliveryPlaceState>(
      builder: (context, state) => CheckoutAddressPart(
        state: state,
        placeState: placeState,
        hasSavedAddresses: hasSavedAddresses,
        isMissing: isMissing,
        onChange: () => unawaited(life.pickPlace()),
        onAdd: () => unawaited(life.addAddress()),
        onComplete: () => unawaited(life.completeAddress()),
        onPickup: () => _choosePickup(context),
      ),
    );
  }
}

void _choosePickup(BuildContext context) =>
    _PageLife.of(context)
        .choose(const CheckoutMethodChosen(CheckoutMethod.pickup));

class _Branch extends StatelessWidget {
  const _Branch();

  @override
  Widget build(BuildContext context) {
    final config = context.select(
      (AppConfigBloc bloc) => switch (bloc.state) {
        AppConfigLoaded(:final config) => config,
        AppConfigInitial() || AppConfigLoading() || AppConfigError() => null,
      },
    );
    final life = _PageLife.of(context);
    return CheckoutBranchPart(
      branch: config?.branch,
      hours: config?.openingHours,
      phone: config?.restaurantPhone,
      onOpenMap: () => unawaited(life.openMap()),
      onCall: () => unawaited(life.callBranch()),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time({super.key});

  @override
  Widget build(BuildContext context) {
    final (:method, :options, :times, :choice) = context.select(
      (CheckoutBloc bloc) => (
        method: bloc.state.draft.method,
        options: bloc.state.options,
        times: bloc.state.times,
        choice: bloc.state.draft.time,
      ),
    );
    final life = _PageLife.of(context);
    return CheckoutTimePart(
      method: method,
      options: options,
      times: times,
      choice: choice,
      onAsap: () => life.choose(const CheckoutTimeChosen(AsapChoice())),
      onSlot: () => unawaited(life.openTimeSheet()),
      onRetry: () => unawaited(life.readConfigAgain()),
    );
  }
}

class _Phone extends StatelessWidget {
  const _Phone();

  @override
  Widget build(BuildContext context) {
    final (:method, :accountPhone, :phone) = context.select(
      (CheckoutBloc bloc) => (
        method: bloc.state.draft.method,
        accountPhone: bloc.state.accountPhone,
        phone: bloc.state.draft.phone,
      ),
    );
    final life = _PageLife.of(context);
    return CheckoutPhonePart(
      method: method,
      accountPhone: accountPhone,
      phone: phone,
      onChange: () => unawaited(life.openPhoneSheet()),
      onAdd: () => unawaited(life.addPhone()),
    );
  }
}

class _Payment extends StatelessWidget {
  const _Payment({super.key});

  @override
  Widget build(BuildContext context) {
    final (
      :method,
      :options,
      :times,
      :payment,
      :transferBlock,
      :lost,
      :sentPayment,
    ) = context.select(
      (CheckoutBloc bloc) => (
        method: bloc.state.draft.method,
        options: bloc.state.options,
        times: bloc.state.times,
        payment: bloc.state.draft.payment,
        transferBlock: bloc.state.transferBlock,
        lost: bloc.state.changes.whereType<TransferLost>().firstOrNull,
        // The draft is cash already: the method lost is the one that was
        // sent.
        sentPayment: bloc.state.sentPayment,
      ),
    );
    return CheckoutPaymentPart(
      method: method,
      options: options,
      times: times,
      payment: payment,
      transferBlock: transferBlock,
      transferLost: switch ((lost, sentPayment)) {
        (TransferLost(:final reason), final method?) => (
          reason: reason,
          method: method,
        ),
        _ => null,
      },
      onChosen: (method) =>
          _PageLife.of(context).choose(CheckoutPaymentChosen(method)),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({super.key});

  @override
  Widget build(BuildContext context) {
    final (
      :lines,
      :bill,
      :pricing,
      :method,
      :hasPlace,
      :isAllOut,
      :changes,
      :cart,
    ) = context.select(
      (CheckoutBloc bloc) => (
        lines: bloc.state.billedLines,
        bill: bloc.state.bill,
        pricing: bloc.state.pricing,
        method: bloc.state.draft.method,
        hasPlace: bloc.state.draft.place is! NoPlace,
        isAllOut: bloc.state.block == ConfirmBlock.allOut,
        changes: bloc.state.changes,
        cart: bloc.state.cart,
      ),
    );
    final menu = context.select((CartMenuBloc bloc) => bloc.state.menu);
    final areaName = context.select(
      (DeliveryPlaceBloc bloc) => switch (bloc.state.area) {
        AreaFound(:final area) => area.name,
        NoArea() || AreaPending() || AreaMissing() => null,
      },
    );
    final send = context.select((OrderSendBloc bloc) => bloc.state);
    return CheckoutSummary(
      lines: lines,
      bill: bill,
      pricing: pricing,
      method: method,
      hasPlace: hasPlace,
      menu: menu,
      isAllOut: isAllOut,
      onRetry: () => switch (method) {
        // The pickup bill is the bloc's own (Q32).
        CheckoutMethod.delivery => _PageLife.of(context).retryCartBill(),
        CheckoutMethod.pickup => context.read<CheckoutBloc>().add(
          const CheckoutRetried(),
        ),
      },
      onEditCart: context.pop,
      changes: changes,
      cart: cart,
      areaName: areaName,
      send: send,
    );
  }
}

/// The fixed button: «العودة إلى السلة» when every item is out (Q28), else
/// «تأكيد الطلب» or «متابعة إلى التحويل» with the total. The order of the page
/// takes its place while it has no sure answer: «إعادة المحاولة» taps the same
/// way, and the app checks before it sends again (Z4).
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final (:kind, :total, :isBusy) = context.select((CheckoutBloc bloc) {
      final state = bloc.state;
      return (
        kind: switch ((state.block, state.draft.payment)) {
          (ConfirmBlock.allOut, _) => CheckoutFooterKind.backToCart,
          (_, PaymentMethod.cash) => CheckoutFooterKind.confirm,
          (_, PaymentMethod.vodafoneCash || PaymentMethod.instapay) =>
            CheckoutFooterKind.toTransfer,
        },
        total: switch (state.bill) {
          FullBill(:final preview) => preview.total,
          LocalBill(:final subtotal) => subtotal,
          null => null,
        },
        isBusy: state.isBusy,
      );
    });
    final send = context.select((OrderSendBloc bloc) => bloc.state);
    return CheckoutFooter(
      kind: kind,
      total: total,
      isBusy: isBusy,
      send: send,
      onTap: switch (kind) {
        CheckoutFooterKind.backToCart => context.pop,
        CheckoutFooterKind.confirm || CheckoutFooterKind.toTransfer =>
          () => unawaited(_PageLife.of(context).confirm()),
      },
    );
  }
}
