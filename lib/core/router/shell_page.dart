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
import '../l10n/generated/app_localizations.dart';
import '../widgets/hika_bottom_nav.dart';
import '../widgets/hika_snackbar.dart';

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
          // The stored cart read at app start comes with its account, so it is
          // not priced until it is opened or changed.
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
