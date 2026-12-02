import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/hika_bottom_nav.dart';
import '../widgets/offline_bar.dart';

/// The root shell: wraps the 5-tab navigator with [HikaBottomNav] and an
/// [OfflineBar] that appears above the nav when connectivity is lost.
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
            onTap: (tab) {
              final index = HikaNavTab.values.indexOf(tab);
              shell.goBranch(
                index,
                // Tapping the active tab resets to the branch's initial route.
                initialLocation: index == shell.currentIndex,
              );
            },
          ),
        ],
      ),
    );
  }
}
