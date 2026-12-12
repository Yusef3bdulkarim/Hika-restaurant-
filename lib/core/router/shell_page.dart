import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/widgets/session_lost_sheet.dart';
import '../../features/cart/domain/entities/cart_line.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/cart/presentation/fly_to_cart.dart';
import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/hika_bottom_nav.dart';
import '../widgets/hika_snackbar.dart';
import '../widgets/offline_bar.dart';

/// Tabs that need an account, with the reason the Auth page shows a guest.
const _gatedTabs = {
  HikaNavTab.cart: AuthReason.general,
  HikaNavTab.orders: AuthReason.orders,
  HikaNavTab.account: AuthReason.general,
};

/// The root shell: wraps the 5-tab navigator with [HikaBottomNav] and an
/// [OfflineBar] that appears above the nav when connectivity is lost. The
/// cart tab shows the pieces in [CartBloc] and carries [cartTabKey] (the
/// [flyToCart] target), and each new [CartNotice] shows its snackbar here,
/// once for the whole app.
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
      child: BlocListener<CartBloc, CartState>(
        listenWhen: (prev, curr) =>
            curr.notice != null && curr.notice != prev.notice,
        listener: (context, state) => _showCartNotice(context, state.notice!),
        child: Scaffold(
          body: Column(
            children: [
              Expanded(child: shell),
              BlocBuilder<ConnectivityBloc, ConnectivityState>(
                buildWhen: (prev, curr) => prev != curr,
                builder: (context, state) {
                  if (state is ConnectivityOffline) {
                    return OfflineBar(
                      message: AppLocalizations.of(context).offlineTitle,
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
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
    );
  }

  void _showCartNotice(BuildContext context, CartNotice notice) {
    final l10n = AppLocalizations.of(context);
    switch (notice) {
      case CartAddedNotice():
        showHikaSnackbar(
          context,
          l10n.cartAdded,
          actionLabel: l10n.cartView,
          onAction: () {
            if (context.mounted) _onTabTap(context, HikaNavTab.cart);
          },
        );
      case CartCappedNotice():
        showHikaSnackbar(context, l10n.cartQtyCapped(maxLineQty));
      case CartSaveFailedNotice():
        showHikaSnackbar(
          context,
          l10n.cartSaveFailed,
          tone: HikaSnackbarTone.error,
        );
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
