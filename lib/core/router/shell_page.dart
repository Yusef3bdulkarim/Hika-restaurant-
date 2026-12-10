import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/hika_bottom_nav.dart';
import '../widgets/offline_bar.dart';

/// Tabs that need an account, with the reason the Auth page shows a guest.
const _gatedTabs = {
  HikaNavTab.cart: AuthReason.general,
  HikaNavTab.orders: AuthReason.orders,
  HikaNavTab.account: AuthReason.general,
};

/// The root shell: wraps the 5-tab navigator with [HikaBottomNav] and an
/// [OfflineBar] that appears above the nav when connectivity is lost.
///
/// A gated tab goes through [requireAccount] first and switches only when it
/// returns `true`.
class ShellPage extends StatelessWidget {
  const ShellPage({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          HikaBottomNav(
            currentTab: HikaNavTab.values[shell.currentIndex],
            onTap: (tab) => _onTabTap(context, tab),
          ),
        ],
      ),
    );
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
