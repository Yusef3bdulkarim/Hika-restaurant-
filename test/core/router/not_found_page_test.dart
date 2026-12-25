import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/router/not_found_page.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_addresses_bloc.dart';
import '../../helpers/mock_app_config_bloc.dart';
import '../../helpers/mock_cart_bloc.dart';
import '../../helpers/mock_cart_page_bloc.dart';
import '../../helpers/mock_delivery_place_bloc.dart';
import '../../helpers/mock_home_bloc.dart';
import '../../helpers/mock_order_send_bloc.dart';
import '../../helpers/mock_waiting_transfer_bloc.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  // The home tab gets its bloc from sl. This state draws no animation.
  setUp(
    () => sl.registerFactory<HomeBloc>(
      () => mockHomeBloc(initial: const HomeState(status: ViewStatus.empty)),
    ),
  );
  tearDown(() => sl.reset());

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = createRouter(
      flavor: Flavor.prod,
      overrideInitialLocation: AppRoutes.home,
    );
    addTearDown(router.dispose);
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthGuest(),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ConnectivityBloc>(
            create: (_) => _MockConnectivityBloc(),
          ),
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: mockCartBloc()),
          BlocProvider<CartPageBloc>.value(value: mockCartPageBloc()),
          BlocProvider<DeliveryPlaceBloc>.value(value: mockDeliveryPlaceBloc()),
          BlocProvider<AddressesBloc>.value(value: mockAddressesBloc()),
          BlocProvider<AppConfigBloc>.value(value: mockAppConfigBloc()),
          BlocProvider<OrderSendBloc>.value(value: mockOrderSendBloc()),
          BlocProvider<WaitingTransferBloc>.value(
            value: mockWaitingTransferBloc(),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: HikaTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('NotFoundPage', () {
    testWidgets('should navigate home when go-home button tapped', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      // Navigate to an unknown route to trigger NotFoundPage.
      router.go('/unknown-path');
      await tester.pumpAndSettle();

      expect(find.byType(NotFoundPage), findsOneWidget);

      // Tap the go-home button.
      await tester.tap(find.text('العودة للرئيسية'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(NotFoundPage), findsNothing);
    });
  });
}
