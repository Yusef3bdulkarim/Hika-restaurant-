import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/app.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/cart/presentation/cart_area_listener.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_addresses_bloc.dart';
import '../../../helpers/mock_app_config_bloc.dart';
import '../../../helpers/mock_cart_bloc.dart';
import '../../../helpers/mock_cart_page_bloc.dart';
import '../../../helpers/mock_delivery_place_bloc.dart';
import '../../../helpers/mock_home_bloc.dart';
import '../../../helpers/mock_order_send_bloc.dart';
import '../../../helpers/mock_waiting_transfer_bloc.dart';

void main() {
  late StreamController<DeliveryPlaceState> changes;
  late StreamController<AppConfigState> configs;
  late MockDeliveryPlaceBloc placeBloc;
  late MockCartPageBloc pageBloc;

  setUpAll(() => registerFallbackValue(const CartPageRetried()));

  setUp(() {
    changes = StreamController<DeliveryPlaceState>();
    configs = StreamController<AppConfigState>();
    placeBloc = mockDeliveryPlaceBloc(changes: changes.stream);
    pageBloc = mockCartPageBloc();
  });

  tearDown(() async {
    await changes.close();
    await configs.close();
  });

  /// The events sent since the last call.
  List<CartPageEvent> takeSent() {
    final sent = verify(() => pageBloc.add(captureAny())).captured;
    return sent.cast<CartPageEvent>();
  }

  void expectNothingSent() => verifyNever(() => pageBloc.add(any()));

  group('CartAreaListener', () {
    /// Pumps the listener, emits [before] and forgets what it sent, then emits
    /// [states].
    Future<void> emit(
      WidgetTester tester,
      List<DeliveryPlaceState> states, {
      List<DeliveryPlaceState> before = const [],
    }) async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
            BlocProvider<AppConfigBloc>.value(
              value: mockAppConfigBloc(changes: configs.stream),
            ),
            BlocProvider<CartPageBloc>.value(value: pageBloc),
          ],
          child: const CartAreaListener(child: SizedBox()),
        ),
      );
      before.forEach(changes.add);
      await tester.pump();
      clearInteractions(pageBloc);
      states.forEach(changes.add);
      await tester.pump();
    }

    testWidgets('should send nothing when the place is not ready', (
      tester,
    ) async {
      await emit(tester, const [_reading]);

      expectNothingSent();
    });

    testWidgets('should send nothing when there is no account', (tester) async {
      await emit(tester, const [_guest], before: [_found()]);

      expectNothingSent();
    });

    testWidgets('should send one null area when it is ready with no place', (
      tester,
    ) async {
      await emit(tester, const [_reading, _noPlace]);

      expect(takeSent(), const [_noAreaEvent]);
    });

    final firstData = [
      (name: 'open', state: _found()),
      (name: 'closed', state: _found(isOpen: false)),
      (name: 'missing', state: _missing),
    ];
    for (final (:name, :state) in firstData) {
      testWidgets('should send the stored area as pending, then its first data '
          'when it says $name', (tester) async {
        await emit(tester, [_reading, _pending, state]);

        expect(takeSent(), [_pendingEvent, _eventOf(state)]);
      });
    }

    final updates = [
      (name: 'the fee changes', from: _found(), to: _found(fee: _fixed(35))),
      (
        name: 'the fee becomes by phone',
        from: _found(),
        to: _found(fee: const FeeByPhone(minutes: null)),
      ),
      (name: 'the area closes', from: _found(), to: _found(isOpen: false)),
      (name: 'the area opens again', from: _found(isOpen: false), to: _found()),
      (name: 'the area is removed', from: _found(), to: _missing),
      (name: 'the area comes back', from: _missing, to: _found()),
    ];
    for (final (:name, :from, :to) in updates) {
      testWidgets('should send the new data once when $name', (tester) async {
        await emit(tester, [to], before: [_pending, from]);

        expect(takeSent(), [_eventOf(to)]);
      });
    }

    final sameBill = [
      (name: 'name', state: _found(name: 'منطقة جديدة')),
      (name: 'time', state: _found(fee: _fixed(25, minutes: 60))),
      (
        name: 'center',
        state: _found(center: const GeoLocation(lat: 31, lng: 32)),
      ),
    ];
    for (final (:name, :state) in sameBill) {
      testWidgets('should send nothing when the $name of the area changes', (
        tester,
      ) async {
        await emit(tester, [state], before: [_found()]);

        expectNothingSent();
      });
    }

    testWidgets('should send one event when the fee changed while the areas '
        'could not be read', (tester) async {
      final changed = _found(fee: _fixed(35));

      await emit(tester, [_pending, changed], before: [_found()]);

      expect(takeSent(), [_eventOf(changed)]);
    });

    testWidgets('should send nothing when the areas are back with the same '
        'fee', (tester) async {
      await emit(tester, [_pending, _found()], before: [_found()]);

      expectNothingSent();
    });

    testWidgets('should send the new area when another one is chosen', (
      tester,
    ) async {
      final other = _found(place: const AreaPlace('area2'));

      await emit(tester, [other], before: [_found()]);

      expect(takeSent(), [_eventOf(other)]);
    });

    testWidgets('should send a null area when the place is gone', (
      tester,
    ) async {
      await emit(tester, const [_noPlace], before: [_found(place: _home)]);

      expect(takeSent(), const [_noAreaEvent]);
    });

    testWidgets('should send nothing when an address with the same area is '
        'chosen', (tester) async {
      await emit(
        tester,
        [_found(place: _home), _found(place: _home, address: _homeAddress)],
        before: [_found()],
      );

      expectNothingSent();
    });

    testWidgets('should send the new area once when the area of the address '
        'changes', (tester) async {
      final moved = _found(
        place: const AddressPlace(addressId: 'home', areaId: 'area2'),
      );

      await emit(tester, [moved], before: [_found(place: _home)]);

      expect(takeSent(), [_eventOf(moved)]);
    });

    testWidgets('should send nothing when only a notice comes', (tester) async {
      await emit(
        tester,
        [_found(notice: const DeliveryPlaceSaveFailedNotice(1))],
        before: [_found()],
      );

      expectNothingSent();
    });

    testWidgets('should send the area with the other uid when another account '
        'has the same area', (tester) async {
      await emit(
        tester,
        [const DeliveryPlaceState(uid: 'u2'), _found(uid: 'u2')],
        before: [_found()],
      );

      expect(takeSent(), [_eventOf(_found(uid: 'u2'))]);
    });

    testWidgets('should send the area again when the same account comes '
        'back', (tester) async {
      await emit(
        tester,
        const [_guest, _reading, _pending],
        before: [_found()],
      );

      expect(takeSent(), const [_pendingEvent]);
    });

    group('free delivery', () {
      /// Pumps the listener, then emits [states] of the config.
      Future<void> emitConfigs(
        WidgetTester tester,
        List<AppConfigState> states,
      ) async {
        await emit(tester, const []);
        states.forEach(configs.add);
        await tester.pump();
      }

      testWidgets('should be sent when the config is loaded', (tester) async {
        await emitConfigs(tester, [const AppConfigLoading(), _config(200)]);

        expect(takeSent(), const [CartPageFreeDeliveryChanged(200)]);
      });

      testWidgets('should be sent again when it changes and when it ends', (
        tester,
      ) async {
        await emitConfigs(tester, [_config(200), _config(300), _config(null)]);

        expect(takeSent(), const [
          CartPageFreeDeliveryChanged(200),
          CartPageFreeDeliveryChanged(300),
          CartPageFreeDeliveryChanged(null),
        ]);
      });

      testWidgets('should not be sent when the config has none', (
        tester,
      ) async {
        await emitConfigs(tester, [_config(null)]);

        expectNothingSent();
      });

      testWidgets('should not be sent again when another load fails or has the '
          'same one', (tester) async {
        await emitConfigs(tester, [
          _config(200),
          const AppConfigLoading(),
          const AppConfigError(NetworkFailure()),
          _config(200),
        ]);

        expect(takeSent(), const [CartPageFreeDeliveryChanged(200)]);
      });
    });
  });

  group('App', () {
    setUp(() {
      final authBloc = _MockAuthBloc();
      whenListen(
        authBloc,
        const Stream<AuthState>.empty(),
        initialState: const AuthUnknown(),
      );
      final connectivityBloc = _MockConnectivityBloc();
      whenListen(
        connectivityBloc,
        const Stream<ConnectivityState>.empty(),
        initialState: const ConnectivityInitial(),
      );
      final splashBloc = _MockSplashBloc();
      whenListen(
        splashBloc,
        Stream<SplashState>.value(const SplashNavigate(SplashRoute.home)),
        initialState: const SplashNavigate(SplashRoute.home),
      );
      sl
        ..registerLazySingleton<AuthBloc>(() => authBloc)
        ..registerLazySingleton<AppConfigBloc>(
          () => mockAppConfigBloc(changes: configs.stream),
        )
        ..registerLazySingleton<ConnectivityBloc>(() => connectivityBloc)
        ..registerLazySingleton<CartBloc>(mockCartBloc)
        ..registerLazySingleton<CartPageBloc>(() => pageBloc)
        ..registerLazySingleton<DeliveryPlaceBloc>(() => placeBloc)
        ..registerLazySingleton<AddressesBloc>(mockAddressesBloc)
        ..registerLazySingleton<OrderSendBloc>(mockOrderSendBloc)
        ..registerLazySingleton<WaitingTransferBloc>(mockWaitingTransferBloc)
        ..registerFactory<HomeBloc>(
          () =>
              mockHomeBloc(initial: const HomeState(status: ViewStatus.empty)),
        )
        ..registerFactory<SplashBloc>(() => splashBloc)
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    testWidgets('should send the area to the CartPageBloc when the place is '
        'ready', (tester) async {
      // Arrange
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      // Act
      changes.add(_pending);
      await tester.pumpAndSettle();

      // Assert
      expect(takeSent(), const [_pendingEvent]);
    });

    testWidgets('should send the free delivery to the CartPageBloc when the '
        'config is loaded', (tester) async {
      // Arrange
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      // Act
      configs.add(_config(200));
      await tester.pumpAndSettle();

      // Assert
      expect(takeSent(), const [CartPageFreeDeliveryChanged(200)]);
    });
  });
}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

class _MockSplashBloc extends MockBloc<SplashEvent, SplashState>
    implements SplashBloc {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

const _noAreaEvent = CartPageAreaChanged(uid: 'u1', areaId: null, area: null);
const _pendingEvent = CartPageAreaChanged(
  uid: 'u1',
  areaId: 'area1',
  area: null,
  isPending: true,
);

/// The event of [state], whose area is here or missing.
CartPageAreaChanged _eventOf(DeliveryPlaceState state) => CartPageAreaChanged(
  uid: state.uid!,
  areaId: state.place.areaId,
  area: switch (state.area) {
    AreaFound(:final area) => area,
    NoArea() || AreaPending() || AreaMissing() => null,
  },
);

AppConfigLoaded _config(int? freeDeliveryMinOrder) => AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    freeDeliveryMinOrder: freeDeliveryMinOrder,
  ),
);

const _guest = DeliveryPlaceState();
const _reading = DeliveryPlaceState(uid: 'u1');
const _noPlace = DeliveryPlaceState(uid: 'u1', isReady: true);
const _pending = DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: AreaPlace('area1'),
  area: AreaPending(),
);
const _missing = DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: AreaPlace('area1'),
  area: AreaMissing(),
);

const _home = AddressPlace(addressId: 'home', areaId: 'area1');
final _homeAddress = Address(
  id: 'home',
  label: const HomeLabel(),
  areaId: 'area1',
  description: 'بجوار المسجد',
  location: null,
  createdAt: DateTime(2026),
);

FixedFee _fixed(int amount, {int minutes = 45}) =>
    FixedFee(amount: amount, minutes: minutes);

/// A ready [place] with its live area: open, 25 by default.
DeliveryPlaceState _found({
  String uid = 'u1',
  DeliveryPlace place = const AreaPlace('area1'),
  String name = 'منطقة ج',
  AreaFee? fee,
  bool isOpen = true,
  GeoLocation center = const GeoLocation(lat: 30, lng: 31),
  Address? address,
  DeliveryPlaceNotice? notice,
}) => DeliveryPlaceState(
  uid: uid,
  isReady: true,
  place: place,
  address: address,
  area: AreaFound(
    DeliveryArea(
      id: place.areaId!,
      name: name,
      group: AreaGroup.city,
      fee: fee ?? _fixed(25),
      isOpen: isOpen,
      center: center,
      limitKm: 3,
    ),
  ),
  notice: notice,
);
