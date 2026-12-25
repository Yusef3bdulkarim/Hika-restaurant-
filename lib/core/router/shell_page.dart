import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/address/domain/entities/delivery_place.dart';
import '../../features/address/presentation/addresses_notice.dart';
import '../../features/address/presentation/bloc/delivery_place_bloc.dart';
import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/widgets/session_lost_sheet.dart';
import '../../features/cart/domain/entities/cart_line.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/cart/presentation/bloc/cart_page_bloc.dart';
import '../../features/cart/presentation/fly_to_cart.dart';
import '../../features/checkout/presentation/bloc/order_send_bloc.dart';
import '../../features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/hika_bottom_nav.dart';
import '../widgets/hika_snackbar.dart';
import 'app_routes.dart';

/// Tabs that need an account, with the reason the Auth page shows a guest.
const _gatedTabs = {
  HikaNavTab.cart: AuthReason.general,
  HikaNavTab.orders: AuthReason.orders,
  HikaNavTab.account: AuthReason.general,
};

/// The root shell: wraps the 5-tab navigator with [HikaBottomNav]. It shows
/// no offline bar (offline policy: each page shows its own offline state).
/// The cart tab shows the pieces in [CartBloc] and carries [cartTabKey] (the
/// [flyToCart] target), and each new [CartNotice], [DeliveryPlaceNotice] or
/// notice of the saved addresses ([AddressesNoticeListener]) shows its snackbar
/// here, once for the whole app. Each cart change goes to the [CartPageBloc],
/// so the bill is ready before the cart tab opens.
///
/// An order of the [OrderSendBloc] that the checkout does not show is told
/// here (P4): arrived while its page was left, at app start, or with another
/// cart (Z8, Z9) → «وصل طلبك إلى المطعم» with «عرض الطلب» · not there after
/// its page was left → «لم يصل طلبك ويمكن إرساله من السلة». An arrival that
/// came before the shell was built, under the splash, is said once it is
/// built ([OrderSendIdle.untold]). «عرض الطلب» of an order that is a
/// transfer, or may be one, opens its transfer page (X6).
///
/// The hold of the order of the [WaitingTransferBloc] that ended while its
/// transfer page was not shown is told here too (P1, P4): the items are back
/// → «انتهت مدة الحجز وأعيدت الأصناف إلى السلة» · the cart had other items →
/// «انتهت مدة الحجز وألغي الطلب», both with «عرض التفاصيل», which opens that
/// page. One that ended before the shell was built is told once it is.
///
/// A gated tab goes through [requireAccount] first and switches only when it
/// returns `true`. A lost session is shown once: a snackbar when it was
/// already lost as the shell first builds, the session lost sheet when it
/// happens later.
class ShellPage extends StatelessWidget {
  const ShellPage({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return _SessionLostListener(
      child: _SendNoticeListener(
        child: _HoldOverNoticeListener(
          child: MultiBlocListener(
            listeners: [
              BlocListener<CartBloc, CartState>(
                listenWhen: (prev, curr) =>
                    curr.notice != null && curr.notice != prev.notice,
                listener: (context, state) =>
                    _showCartNotice(context, state.notice!),
              ),
              BlocListener<DeliveryPlaceBloc, DeliveryPlaceState>(
                listenWhen: (prev, curr) =>
                    curr.notice != null && curr.notice != prev.notice,
                listener: (context, state) =>
                    _showPlaceNotice(context, state.place, state.notice!),
              ),
              // The stored cart read at app start comes with its account, so
              // it is not priced until it is opened or changed.
              BlocListener<CartBloc, CartState>(
                listenWhen: (prev, curr) => prev.uid != curr.uid,
                listener: (context, state) => context.read<CartPageBloc>().add(
                  CartPageAccountChanged(uid: state.uid),
                ),
              ),
              BlocListener<CartBloc, CartState>(
                listenWhen: (prev, curr) =>
                    prev.uid == curr.uid && prev.cart != curr.cart,
                listener: (context, state) => context.read<CartPageBloc>().add(
                  CartPageCartChanged(uid: state.uid, cart: state.cart),
                ),
              ),
            ],
            child: AddressesNoticeListener(
              child: Scaffold(
                body: Column(
                  children: [
                    Expanded(child: shell),
                    BlocSelector<CartBloc, CartState, (int, String?)>(
                      selector: (state) => (state.cart.pieces, state.uid),
                      builder: (context, cart) => HikaBottomNav(
                        currentTab: HikaNavTab.values[shell.currentIndex],
                        onTap: (tab) => _onTabTap(context, tab),
                        cartCount: cart.$1,
                        cartOwner: cart.$2,
                        cartTabKey: cartTabKey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCartNotice(BuildContext context, CartNotice notice) {
    final l10n = AppLocalizations.of(context);
    switch (notice) {
      case CartCappedNotice():
        showHikaSnackbar(context, l10n.cartQtyCapped(maxLineQty));
      case CartMergedNotice():
        showHikaSnackbar(
          context,
          l10n.cartLineMerged,
          tone: HikaSnackbarTone.success,
        );
      case CartClearedNotice():
        // Read now: the snackbar can outlive this context.
        final bloc = context.read<CartBloc>();
        showHikaUndoSnackbar(
          context,
          l10n.cartCleared,
          () => bloc.add(const CartRestoreRequested()),
        );
      case CartPromoReplacedNotice():
        showHikaSnackbar(
          context,
          l10n.cartPromoReplaced,
          tone: HikaSnackbarTone.success,
        );
      case CartSaveFailedNotice():
        showHikaSnackbar(
          context,
          l10n.cartSaveFailed,
          tone: HikaSnackbarTone.error,
        );
      // The confirmation page says it: no «تم إفراغ السلة» (Z7).
      case CartOrderedNotice():
        break;
      // The page of the cancelled order tells what happened to its lines.
      case CartReturnedNotice():
        break;
    }
  }

  void _showPlaceNotice(
    BuildContext context,
    DeliveryPlace place,
    DeliveryPlaceNotice notice,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (notice) {
      case DeliveryPlaceSaveFailedNotice():
        final message = switch (place) {
          AddressPlace() => l10n.placeAddressSaveFailed,
          AreaPlace() || NoPlace() => l10n.placeSaveFailed,
        };
        showHikaSnackbar(context, message, tone: HikaSnackbarTone.error);
    }
  }

  Future<void> _onTabTap(BuildContext context, HikaNavTab tab) async {
    final reason = _gatedTabs[tab];
    if (reason != null && !await requireAccount(context, reason)) return;
    final index = HikaNavTab.values.indexOf(tab);
    shell.goBranch(
      index,
      // Tapping the active tab resets to the branch's initial route.
      initialLocation: index == shell.currentIndex,
    );
  }
}

/// Shows a lost session once, then sends [AuthSessionLostSeen]: lost as the
/// shell first builds (found during the splash) → snackbar with a sign in
/// action · lost later → [showSessionLostSheet].
class _SessionLostListener extends StatefulWidget {
  const _SessionLostListener({required this.child});

  final Widget child;

  @override
  State<_SessionLostListener> createState() => _SessionLostListenerState();
}

class _SessionLostListenerState extends State<_SessionLostListener> {
  @override
  void initState() {
    super.initState();
    final bloc = context.read<AuthBloc>();
    if (!_isLost(bloc.state)) return;
    bloc.add(const AuthSessionLostSeen());
    // A snackbar cannot be shown while the first frame builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showSnackbar();
    });
  }

  static bool _isLost(AuthState state) =>
      state is AuthGuest && state.sessionLost;

  void _showSnackbar() {
    final l10n = AppLocalizations.of(context);
    showHikaSnackbar(
      context,
      l10n.sessionLostTitle,
      actionLabel: l10n.sessionLostSignIn,
      onAction: () {
        if (mounted) requireAccount(context, AuthReason.general);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, curr) => _isLost(curr),
      listener: (context, _) {
        context.read<AuthBloc>().add(const AuthSessionLostSeen());
        showSessionLostSheet(context);
      },
      child: widget.child,
    );
  }
}

/// Says what the [OrderSendBloc] tells the shell (P4). An arrival that came
/// before the shell was built is said once, after its first frame; each one
/// said goes back as [OrderSendArrivalTold].
class _SendNoticeListener extends StatefulWidget {
  const _SendNoticeListener({required this.child});

  final Widget child;

  @override
  State<_SendNoticeListener> createState() => _SendNoticeListenerState();
}

class _SendNoticeListenerState extends State<_SendNoticeListener> {
  @override
  void initState() {
    super.initState();
    final untold = switch (context.read<OrderSendBloc>().state) {
      OrderSendIdle(:final untold?) => untold,
      final OrderSendArrived arrived when !arrived.isWatched => arrived,
      OrderSendIdle() ||
      OrderSendArrived() ||
      OrderSending() ||
      OrderSendChecking() ||
      OrderSendUnknown() ||
      OrderSendMissing() ||
      OrderSendRejected() ||
      OrderSendChanged() ||
      OrderSendRefused() => null,
    };
    if (untold == null) return;
    // A snackbar cannot be shown while the first frame builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tellArrived(untold);
    });
  }

  /// Read as the state comes: the cart is emptied for the order only after
  /// it, as the checkout reads it too.
  void _showSendNotice(BuildContext context, OrderSendState state) {
    switch (state) {
      case OrderSendArrived(:final sent, :final isWatched):
        // The checkout opens the confirmation in its place.
        if (isWatched && sent.isStillIn(context.read<CartBloc>().state.cart)) {
          return;
        }
        _tellArrived(state);
      case OrderSendMissing(isWatched: false):
        showHikaSnackbar(
          context,
          AppLocalizations.of(context).orderLeftMissing,
          tone: HikaSnackbarTone.error,
        );
      // The checkout shows them, or there is nothing to tell.
      case OrderSendMissing() ||
          OrderSendIdle() ||
          OrderSending() ||
          OrderSendChecking() ||
          OrderSendUnknown() ||
          OrderSendRejected() ||
          OrderSendChanged() ||
          OrderSendRefused():
        break;
    }
  }

  /// «وصل طلبك إلى المطعم» with «عرض الطلب».
  void _tellArrived(OrderSendArrived arrived) {
    final l10n = AppLocalizations.of(context);
    final OrderSendArrived(:sent, :number, :isTransfer) = arrived;
    // Read now: the snackbar can outlive this context.
    final router = GoRouter.of(context);
    showHikaSnackbar(
      context,
      l10n.orderArrived,
      tone: HikaSnackbarTone.success,
      actionLabel: l10n.orderArrivedShow,
      // The transfer page sends one that does not wait on to page 19.
      onAction: () => isTransfer == false
          ? router.pushNamed(
              AppRoutes.orderPlacedName,
              pathParameters: {'id': sent.id},
              extra: number,
            )
          : router.pushNamed(
              AppRoutes.transferName,
              pathParameters: {'id': sent.id},
            ),
    );
    context.read<OrderSendBloc>().add(OrderSendArrivalTold(sent.id));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrderSendBloc, OrderSendState>(
      listenWhen: (prev, curr) => prev != curr,
      listener: _showSendNotice,
      child: widget.child,
    );
  }
}

/// The ended hold of the [WaitingTransferBloc] order, as the shell tells it.
typedef _HoldOverTold = ({String orderId, HoldOverItems items});

/// Says the hold of the waiting order ended while its transfer page was not
/// shown (P1, P4), once the cart answered for its items. A hold that ended
/// before the shell was built is said once, after its first frame. Items that
/// could not be put back are told as a cancelled order too, so the page and its
/// «إضافة الأصناف إلى السلة» are one tap away (user, 2026-12-24).
class _HoldOverNoticeListener extends StatefulWidget {
  const _HoldOverNoticeListener({required this.child});

  final Widget child;

  @override
  State<_HoldOverNoticeListener> createState() =>
      _HoldOverNoticeListenerState();
}

class _HoldOverNoticeListenerState extends State<_HoldOverNoticeListener> {
  @override
  void initState() {
    super.initState();
    final untold = _toTell(context.read<WaitingTransferBloc>().state);
    if (untold == null) return;
    // A snackbar cannot be shown while the first frame builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tell(untold);
    });
  }

  static _HoldOverTold? _toTell(WaitingTransferState state) {
    if (state.isPageShown) return null;
    return switch (state.end) {
      TransferHoldOver(
        :final order,
        items: final items &&
            (HoldOverItems.returned ||
                HoldOverItems.cartBusy ||
                HoldOverItems.failed),
      ) =>
        (orderId: order.id, items: items),
      TransferHoldOver() ||
      TransferSettled() ||
      TransferDropped() ||
      null => null,
    };
  }

  void _tell(_HoldOverTold told) {
    final l10n = AppLocalizations.of(context);
    // Read now: the snackbar can outlive this context.
    final router = GoRouter.of(context);
    showHikaSnackbar(
      context,
      told.items == HoldOverItems.returned
          ? l10n.holdOverEndedReturned
          : l10n.holdOverEndedCancelled,
      actionLabel: l10n.holdOverDetails,
      onAction: () => router.pushNamed(
        AppRoutes.transferName,
        pathParameters: {'id': told.orderId},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WaitingTransferBloc, WaitingTransferState>(
      listenWhen: (prev, curr) => prev.end != curr.end && _toTell(curr) != null,
      listener: (context, state) => _tell(_toTell(state)!),
      child: widget.child,
    );
  }
}
