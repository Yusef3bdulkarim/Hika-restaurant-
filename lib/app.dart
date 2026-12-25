import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/config/flavor.dart';
import 'core/di/injection.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/hika_theme.dart';
import 'features/address/presentation/bloc/addresses_bloc.dart';
import 'features/address/presentation/bloc/delivery_place_bloc.dart';
import 'features/address/presentation/place_account_listener.dart';
import 'features/app_config/presentation/bloc/app_config_bloc.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/cart/presentation/bloc/cart_bloc.dart';
import 'features/cart/presentation/bloc/cart_page_bloc.dart';
import 'features/cart/presentation/cart_account_listener.dart';
import 'features/cart/presentation/cart_area_listener.dart';
import 'features/checkout/presentation/bloc/order_send_bloc.dart';
import 'features/checkout/presentation/sent_order_listener.dart';
import 'features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'features/orders/presentation/waiting_transfer_listener.dart';

class App extends StatefulWidget {
  const App({required this.flavor, super.key});

  final Flavor flavor;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router = createRouter(flavor: widget.flavor);
  final ThemeData _theme = HikaTheme.light();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    sl<ConnectivityBloc>().add(const StartListening());
    sl<AuthBloc>().add(const AuthStarted());
    // `onShow`, not `onResume`: a system dialog over the app is not a return.
    _lifecycle = AppLifecycleListener(
      onShow: () => sl<AppConfigBloc>().add(const AppConfigRefreshed()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AppConfigBloc>.value(value: sl<AppConfigBloc>()),
        BlocProvider<ConnectivityBloc>.value(value: sl<ConnectivityBloc>()),
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<CartBloc>.value(value: sl<CartBloc>()),
        BlocProvider<CartPageBloc>.value(value: sl<CartPageBloc>()),
        BlocProvider<DeliveryPlaceBloc>.value(value: sl<DeliveryPlaceBloc>()),
        BlocProvider<AddressesBloc>.value(value: sl<AddressesBloc>()),
        BlocProvider<OrderSendBloc>.value(value: sl<OrderSendBloc>()),
        BlocProvider<WaitingTransferBloc>.value(
          value: sl<WaitingTransferBloc>(),
        ),
      ],
      child: CartAccountListener(
        child: SentOrderListener(
          child: WaitingTransferListener(
            child: PlaceAccountListener(
              child: CartAreaListener(
                child: MaterialApp.router(
                  locale: const Locale('ar'),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  onGenerateTitle: (context) =>
                      AppLocalizations.of(context).appTitle,
                  theme: _theme,
                  routerConfig: _router,
                  builder: (context, child) {
                    return MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.3),
                      ),
                      child: child!,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
