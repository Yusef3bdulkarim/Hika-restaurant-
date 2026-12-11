import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/flavor.dart';
import 'core/di/injection.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/hika_theme.dart';
import 'features/app_config/presentation/bloc/app_config_bloc.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/cart/presentation/bloc/cart_bloc.dart';
import 'features/connectivity/presentation/bloc/connectivity_bloc.dart';

class App extends StatefulWidget {
  const App({required this.flavor, super.key});

  final Flavor flavor;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router = createRouter(flavor: widget.flavor);
  final ThemeData _theme = HikaTheme.light();

  @override
  void initState() {
    super.initState();
    sl<ConnectivityBloc>().add(const StartListening());
    sl<AuthBloc>().add(const AuthStarted());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AppConfigBloc>.value(value: sl<AppConfigBloc>()),
        BlocProvider<ConnectivityBloc>.value(
          value: sl<ConnectivityBloc>(),
        ),
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<CartBloc>.value(value: sl<CartBloc>()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: _onAuthChanged,
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: _theme,
          routerConfig: _router,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.textScalerOf(context).clamp(
                  maxScaleFactor: 1.3,
                ),
              ),
              child: child!,
            );
          },
        ),
      ),
    );
  }

  /// The cart follows the account: signed in → its cart · guest or phone step
  /// not done → no cart · unknown → wait.
  void _onAuthChanged(BuildContext context, AuthState state) {
    final cart = context.read<CartBloc>();
    switch (state) {
      case AuthSignedIn(:final user):
        cart.add(CartUserChanged(user.uid));
      case AuthGuest() || AuthNeedsPhone():
        cart.add(const CartUserChanged(null));
      case AuthUnknown():
        break;
    }
  }
}
