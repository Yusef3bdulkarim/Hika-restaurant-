import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/app.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/waiting_transfer_listener.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/mock_addresses_bloc.dart';
import 'helpers/mock_cart_bloc.dart';
import 'helpers/mock_cart_page_bloc.dart';
import 'helpers/mock_delivery_place_bloc.dart';
import 'helpers/mock_home_bloc.dart';
import 'helpers/mock_order_send_bloc.dart';
import 'helpers/mock_waiting_transfer_bloc.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  @override
  AppConfigState get state => const AppConfigInitial();

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockAuthBloc extends Mock implements AuthBloc {
  @override
  AuthState get state => const AuthUnknown();

  @override
  Stream<AuthState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockSplashBloc extends Mock implements SplashBloc {
  @override
  SplashState get state => const SplashNavigate(SplashRoute.home);

  @override
  Stream<SplashState> get stream =>
      Stream.value(const SplashNavigate(SplashRoute.home));

  @override
  Future<void> close() async {}
}

/// A home state that draws no animation: the loading shimmer never settles.
const _settledHome = HomeState(status: ViewStatus.empty);

void main() {
  group('App', () {
    late _MockAppConfigBloc mockAppConfigBloc;
    late _MockConnectivityBloc mockConnectivityBloc;
    late _MockAuthBloc mockAuthBloc;

    setUp(() {
      mockAppConfigBloc = _MockAppConfigBloc();
      mockConnectivityBloc = _MockConnectivityBloc();
      mockAuthBloc = _MockAuthBloc();
      sl
        ..registerLazySingleton<AuthBloc>(() => mockAuthBloc)
        ..registerLazySingleton<AppConfigBloc>(() => mockAppConfigBloc)
        ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc)
        ..registerLazySingleton<CartBloc>(mockCartBloc)
        ..registerLazySingleton<CartPageBloc>(mockCartPageBloc)
        ..registerLazySingleton<DeliveryPlaceBloc>(mockDeliveryPlaceBloc)
        ..registerLazySingleton<AddressesBloc>(mockAddressesBloc)
        ..registerLazySingleton<OrderSendBloc>(mockOrderSendBloc)
        ..registerLazySingleton<WaitingTransferBloc>(mockWaitingTransferBloc)
        ..registerFactory<HomeBloc>(() => mockHomeBloc(initial: _settledHome))
        ..registerFactory<SplashBloc>(_MockSplashBloc.new)
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    testWidgets('should start on shell page when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.byType(ShellPage), findsOneWidget);
    });

    testWidgets('should show home tab on start', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should lay out right-to-left when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Scaffold).first);
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets(
      'should provide AppConfigBloc and ConnectivityBloc when app starts',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(ShellPage));
        expect(context.read<AppConfigBloc>(), isA<AppConfigBloc>());
        expect(context.read<ConnectivityBloc>(), isA<ConnectivityBloc>());
      },
    );

    testWidgets('should dispatch StartListening to ConnectivityBloc on start', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      verify(() => mockConnectivityBloc.add(const StartListening())).called(1);
    });

    testWidgets('should provide AuthBloc when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(context.read<AuthBloc>(), isA<AuthBloc>());
    });

    testWidgets('should provide CartBloc when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(context.read<CartBloc>(), isA<CartBloc>());
    });

    testWidgets('should provide the CartPageBloc of sl when app starts', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(context.read<CartPageBloc>(), same(sl<CartPageBloc>()));
    });

    testWidgets('should provide the OrderSendBloc of sl when app starts', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(context.read<OrderSendBloc>(), same(sl<OrderSendBloc>()));
    });

    testWidgets('should provide the WaitingTransferBloc of sl, with its '
        'listener, when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(
        context.read<WaitingTransferBloc>(),
        same(sl<WaitingTransferBloc>()),
      );
      expect(find.byType(WaitingTransferListener), findsOneWidget);
    });

    testWidgets('should dispatch AuthStarted to AuthBloc on start', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      verify(() => mockAuthBloc.add(const AuthStarted())).called(1);
    });

    // Every step, as the engine sends them.
    const leaveAndReturn = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];

    void sendLifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('should refresh the config when the user returns to the app', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      sendLifecycle(tester, leaveAndReturn);

      verify(() => mockAppConfigBloc.add(const AppConfigRefreshed())).called(1);
    });

    testWidgets('should not refresh the config when the user leaves the app', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      sendLifecycle(tester, leaveAndReturn.take(3).toList());

      verifyNever(() => mockAppConfigBloc.add(const AppConfigRefreshed()));
      sendLifecycle(tester, leaveAndReturn.skip(3).toList());
    });

    testWidgets(
      'should not refresh the config when a system dialog covered the app',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        sendLifecycle(tester, [
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]);

        verifyNever(() => mockAppConfigBloc.add(const AppConfigRefreshed()));
      },
    );

    testWidgets('should not refresh the config when the app widget is gone', (
      tester,
    ) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      sendLifecycle(tester, leaveAndReturn);

      verifyNever(() => mockAppConfigBloc.add(const AppConfigRefreshed()));
    });

    testWidgets('should clamp text scale to 1.3 when system scale is 2.0', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: App(flavor: Flavor.prod),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Scaffold).first);
      final scaler = MediaQuery.textScalerOf(context);
      expect(scaler, const TextScaler.linear(1.3));
    });

    testWidgets(
      'should navigate from splash to home when no gates and not first launch',
      (tester) async {
        // MockSplashBloc emits SplashNavigate(home) immediately via stream.
        // SplashPage listener fires, navigates to ShellPage at home route.
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        expect(find.byType(ShellPage), findsOneWidget);
        expect(find.byType(SplashPage), findsNothing);
      },
    );
  });

  group('App account', () {
    late StreamController<AuthState> authChanges;
    late MockCartBloc cartBloc;
    late MockDeliveryPlaceBloc placeBloc;
    late MockAddressesBloc addressesBloc;

    setUpAll(() => registerFallbackValue(const CartUserChanged(null)));

    setUp(() {
      authChanges = StreamController<AuthState>();
      final authBloc = _MockStreamAuthBloc();
      whenListen(
        authBloc,
        authChanges.stream,
        initialState: const AuthUnknown(),
      );
      cartBloc = mockCartBloc();
      placeBloc = mockDeliveryPlaceBloc();
      addressesBloc = mockAddressesBloc();
      sl
        ..registerLazySingleton<AuthBloc>(() => authBloc)
        ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
        ..registerLazySingleton<ConnectivityBloc>(_MockConnectivityBloc.new)
        ..registerLazySingleton<CartBloc>(() => cartBloc)
        ..registerLazySingleton<CartPageBloc>(mockCartPageBloc)
        ..registerLazySingleton<DeliveryPlaceBloc>(() => placeBloc)
        ..registerLazySingleton<AddressesBloc>(() => addressesBloc)
        ..registerLazySingleton<OrderSendBloc>(mockOrderSendBloc)
        ..registerLazySingleton<WaitingTransferBloc>(mockWaitingTransferBloc)
        ..registerFactory<HomeBloc>(() => mockHomeBloc(initial: _settledHome))
        ..registerFactory<SplashBloc>(_MockSplashBloc.new)
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() async {
      await authChanges.close();
      await sl.reset();
    });

    Future<void> emitAuth(WidgetTester tester, AuthState state) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();
      authChanges.add(state);
      await tester.pumpAndSettle();
    }

    testWidgets('should send the uid to DeliveryPlaceBloc when the user signs '
        'in', (tester) async {
      await emitAuth(tester, _signedIn);

      verify(() => placeBloc.add(DeliveryPlaceUserChanged(_signedIn.user.uid)))
          .called(1);
    });

    testWidgets('should send the uid to AddressesBloc when the user signs '
        'in', (tester) async {
      await emitAuth(tester, _signedIn);

      verify(() => addressesBloc.add(AddressesUserChanged(_signedIn.user.uid)))
          .called(1);
    });

    testWidgets('should send the uid to CartBloc when the user signs in', (
      tester,
    ) async {
      await emitAuth(tester, _signedIn);

      verify(() => cartBloc.add(const CartUserChanged('u1'))).called(1);
    });

    testWidgets('should send null to CartBloc when the user is a guest', (
      tester,
    ) async {
      await emitAuth(tester, const AuthGuest());

      verify(() => cartBloc.add(const CartUserChanged(null))).called(1);
    });

    testWidgets('should send null to CartBloc when the phone step is not '
        'done', (tester) async {
      await emitAuth(tester, const AuthNeedsPhone(_user));

      verify(() => cartBloc.add(const CartUserChanged(null))).called(1);
    });

    testWidgets('should send nothing to CartBloc when the session is '
        'unknown', (tester) async {
      await emitAuth(tester, const AuthUnknown());

      verifyNever(() => cartBloc.add(any()));
    });
  });
}

class _MockStreamAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _user = AppUser(uid: 'u1', hasProfile: true);
const _signedIn = AuthSignedIn(_user);
