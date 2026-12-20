import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/delete_address.dart';
import 'package:hika_app/features/address/domain/usecases/load_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:hika_app/features/address/domain/usecases/save_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/addresses_notice.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/pages/addresses_page.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/address/presentation/widgets/address_menu_button.dart';
import 'package:hika_app/features/address/presentation/widgets/addresses_skeleton.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_addresses_bloc.dart';
import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_delivery_place_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockDeleteAddress extends Mock implements DeleteAddress {}

class _MockSaveAddress extends Mock implements SaveAddress {}

class _MockLoadDeliveryPlace extends Mock implements LoadDeliveryPlace {}

class _MockSaveDeliveryPlace extends Mock implements SaveDeliveryPlace {}

const _title = 'عناويني';
const _add = 'إضافة عنوان';
const _addLocation = 'إضافة الموقع';
const _edit = 'تعديل';
const _delete = 'حذف';
const _emptyTitle = 'لا توجد عناوين محفوظة';
const _emptyMessage = 'العناوين المحفوظة تجعل الطلب أسرع';
const _errorTitle = 'تعذر تحميل العناوين';
const _errorMessage = 'يمكن المحاولة مرة أخرى بعد لحظات';
const _offlineTitle = 'لا يوجد اتصال بالإنترنت';
const _offlineMessage = 'ستظهر العناوين عند عودة الاتصال';
const _retry = 'إعادة المحاولة';
const _limit5 = 'الحد الأقصى 5 عناوين ويمكن حذف عنوان قديم لإضافة جديد';
const _limit2 = 'الحد الأقصى عنوانان ويمكن حذف عنوان قديم لإضافة جديد';
const _limitPart = 'الحد الأقصى';
const _deleted = 'تم حذف العنوان';
const _deleteFailed = 'تعذر حذف العنوان';
const _undo = 'تراجع';

const _uid = 'u1';
const _signedIn = AuthSignedIn(AppUser(uid: _uid, hasProfile: true));

const _openKey = Key('open the addresses');
const _formKey = Key('the form');
const _gateKey = Key('sign in');

const _point = GeoLocation(lat: 30, lng: 31);

const _station = DeliveryArea(
  id: 'station',
  name: 'المحطة',
  group: AreaGroup.city,
  fee: FixedFee(amount: 25, minutes: 45),
  isOpen: true,
  center: _point,
  limitKm: 1,
);

Address _address(
  String id,
  AddressLabel label, {
  String description = 'بجوار البنك الزراعي',
  GeoLocation? location = _point,
}) => Address(
  id: id,
  label: label,
  areaId: _station.id,
  description: description,
  location: location,
  createdAt: DateTime.utc(2026, 12),
);

final _home = _address('home', const HomeLabel());
final _work = _address('work', const WorkLabel(), location: null);
final _family = _address('family', const OtherLabel('بيت العائلة'));
final _sister = _address('sister', const OtherLabel('بيت أختي'));
final _grandpa = _address('grandpa', const OtherLabel('بيت جدي'));
final _three = [_home, _work, _family];
final _five = [..._three, _sister, _grandpa];

AddressesState _list(List<Address> addresses) => AddressesState(
  uid: _uid,
  status: ViewStatus.success,
  addresses: [
    for (final address in addresses)
      SavedAddress(address: address, area: const AreaFound(_station)),
  ],
);

AddressesState _status(ViewStatus status) =>
    AddressesState(uid: _uid, status: status);

AddressPlace _placeOf(Address address) =>
    AddressPlace(addressId: address.id, areaId: address.areaId);

DeliveryPlaceState _at(DeliveryPlace place) =>
    DeliveryPlaceState(uid: _uid, isReady: true, place: place);

AppConfigState _config({int? maxAddresses = 5}) => AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    maxAddresses: maxAddresses,
  ),
);

void main() {
  setUpAll(() {
    registerFallbackValue(const AddressesRetried());
    registerFallbackValue(const DeliveryPlaceUserChanged(null));
    registerFallbackValue((uid: '', place: const NoPlace() as DeliveryPlace));
    registerFallbackValue((
      draft: const AddressDraft(
        id: '',
        label: HomeLabel(),
        areaId: '',
        description: '',
        location: null,
      ),
      restoreCreatedAt: null as DateTime?,
    ));
  });

  late MockAddressesBloc addressesBloc;
  late MockDeliveryPlaceBloc placeBloc;

  /// The `extra` of every form that opened.
  late List<Object?> forms;

  setUp(() => forms = []);

  /// Opens the page over another one, as the app does. The one below shows the
  /// messages, like the shell.
  Future<void> open(
    WidgetTester tester, {
    required AddressesBloc addresses,
    required DeliveryPlaceBloc place,
    AppConfigState? config,
    AuthState auth = _signedIn,
    Size size = const Size(360, 640),
    double textScale = 1,
    double bottomInset = 0,
    bool settles = true,
  }) async {
    final inset = FakeViewPadding(bottom: bottomInset);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = inset
      ..viewPadding = inset;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final authBloc = _MockAuthBloc();
    whenListen(authBloc, const Stream<AuthState>.empty(), initialState: auth);
    Widget gate(BuildContext _, GoRouterState _) =>
        const Scaffold(key: _gateKey);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => AddressesNoticeListener(
            child: Scaffold(
              body: Center(
                child: TextButton(
                  key: _openKey,
                  onPressed: () => context.push('/addresses'),
                  child: const SizedBox.square(dimension: 48),
                ),
              ),
            ),
          ),
        ),
        GoRoute(path: '/addresses', builder: (_, _) => const AddressesPage()),
        GoRoute(
          path: AppRoutes.address,
          builder: (_, state) => _Form(() => forms.add(state.extra)),
        ),
        GoRoute(path: AppRoutes.auth, builder: gate),
        GoRoute(path: AppRoutes.phone, builder: gate),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<AddressesBloc>.value(value: addresses),
          BlocProvider<DeliveryPlaceBloc>.value(value: place),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(initial: config ?? _config()),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.tap(find.byKey(_openKey));
    if (settles) {
      await tester.pumpAndSettle();
      return;
    }
    // The skeleton never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// [open] on blocs that only record what they are sent.
  Future<void> openOn(
    WidgetTester tester,
    AddressesState state, {
    DeliveryPlace place = const NoPlace(),
    Stream<AddressesState> changes = const Stream.empty(),
    Stream<DeliveryPlaceState> placeChanges = const Stream.empty(),
    AppConfigState? config,
    AuthState auth = _signedIn,
    Size size = const Size(360, 640),
    double textScale = 1,
    double bottomInset = 0,
  }) {
    addressesBloc = mockAddressesBloc(initial: state, changes: changes);
    placeBloc = mockDeliveryPlaceBloc(
      initial: _at(place),
      changes: placeChanges,
    );
    return open(
      tester,
      addresses: addressesBloc,
      place: placeBloc,
      config: config,
      auth: auth,
      size: size,
      textScale: textScale,
      bottomInset: bottomInset,
      settles: switch (state.status) {
        ViewStatus.initial || ViewStatus.loading => false,
        _ => true,
      },
    );
  }

  Finder cardOf(Address address) => find.byWidgetPredicate(
    (widget) => widget is AddressCard && widget.saved.address.id == address.id,
  );

  Finder inCard(Address address, Finder finder) =>
      find.descendant(of: cardOf(address), matching: finder);

  final addButton = find.widgetWithText(HikaButton, _add);

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, Address address) =>
      tapOn(tester, inCard(address, find.text(address.description)));

  Future<void> openMenu(WidgetTester tester, Address address) =>
      tapOn(tester, inCard(address, find.byType(AddressMenuButton)));

  Future<void> tapInMenu(
    WidgetTester tester,
    Address address,
    String row,
  ) async {
    await openMenu(tester, address);
    await tester.tap(find.text(row));
    await tester.pumpAndSettle();
  }

  /// Closes the page that has [key] with [result].
  Future<void> close(WidgetTester tester, Key key, [Object? result]) async {
    Navigator.of(tester.element(find.byKey(key))).pop(result);
    await tester.pumpAndSettle();
  }

  group('AddressesPage views', () {
    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show the skeleton with no button when the status is '
          '${status.name}', (tester) async {
        // Act
        await openOn(tester, _status(status));

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.byType(AddressesSkeleton), findsOneWidget);
        expect(addButton, findsNothing);
      });
    }

    testWidgets('should show the cards in the order of the list when there '
        'are addresses', (tester) async {
      // Act
      await openOn(tester, _list(_three));

      // Assert
      final cards = tester.widgetList<AddressCard>(find.byType(AddressCard));
      expect([for (final card in cards) card.saved.address], _three);
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should have 16 at the sides and 12 over each card when there '
        'are addresses', (tester) async {
      // Act
      await openOn(tester, _list(_three));

      // Assert
      final first = tester.getRect(cardOf(_home));
      expect((first.left, first.right), (16, 360 - 16));
      expect(first.top, 56 + 12);
      expect(tester.getRect(cardOf(_work)).top, first.bottom + 12);
    });

    testWidgets('should be one named radio group for screen readers when there '
        'are addresses', (tester) async {
      // Act
      await openOn(tester, _list(_three), place: _placeOf(_home));

      // Assert
      final group = find.semantics.byPredicate(
        (node) => node.role == SemanticsRole.radioGroup,
      );
      expect(group, findsOne);
      expect(group.evaluate().single.label, _title);
    });

    testWidgets('should show the empty view with one button when there is no '
        'address', (tester) async {
      // Act
      await openOn(tester, _status(ViewStatus.empty));

      // Assert
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(find.text(_emptyMessage), findsOneWidget);
      expect(addButton, findsOneWidget);
    });

    for (final (status, title, message) in const [
      (ViewStatus.offlineEmpty, _offlineTitle, _offlineMessage),
      (ViewStatus.error, _errorTitle, _errorMessage),
    ]) {
      testWidgets('should say «$title» with no add button when the status is '
          '${status.name}', (tester) async {
        // Act
        await openOn(tester, _status(status));

        // Assert
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(addButton, findsNothing);
      });

      testWidgets('should read the addresses again when «$_retry» is tapped '
          'and the status is ${status.name}', (tester) async {
        // Arrange
        await openOn(tester, _status(status));

        // Act
        await tapOn(tester, find.text(_retry));

        // Assert
        verify(() => addressesBloc.add(const AddressesRetried())).called(1);
      });
    }
  });

  group('AddressesPage current address', () {
    testWidgets('should have the badge on the delivery place only when that is '
        'a saved address', (tester) async {
      // Act
      await openOn(tester, _list(_three), place: _placeOf(_work));

      // Assert
      expect(find.byType(HikaBadge), findsOneWidget);
      expect(inCard(_work, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should have no badge when the delivery place is an area', (
      tester,
    ) async {
      // Act
      await openOn(tester, _list(_three), place: AreaPlace(_station.id));

      // Assert
      expect(find.byType(HikaBadge), findsNothing);
    });

    testWidgets('should move the badge when the delivery place changes', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<DeliveryPlaceState>();
      addTearDown(changes.close);
      await openOn(
        tester,
        _list(_three),
        place: _placeOf(_home),
        placeChanges: changes.stream,
      );

      // Act
      changes.add(_at(_placeOf(_work)));
      await tester.pumpAndSettle();

      // Assert
      expect(inCard(_home, find.byType(HikaBadge)), findsNothing);
      expect(inCard(_work, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should choose the address with its area and stay open when '
        'its card is tapped', (tester) async {
      // Arrange
      await openOn(tester, _list(_three), place: _placeOf(_home));

      // Act
      await choose(tester, _work);

      // Assert
      verify(() => placeBloc.add(DeliveryPlaceChosen(_placeOf(_work))))
          .called(1);
      expect(find.byType(AddressesPage), findsOneWidget);
    });

    testWidgets('should do nothing when the current card is tapped', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, _list(_three), place: _placeOf(_home));

      // Act
      await choose(tester, _home);

      // Assert
      verifyNever(() => placeBloc.add(any()));
    });
  });

  group('AddressesPage form', () {
    const guest = AddressesState(status: ViewStatus.empty);

    testWidgets('should open the form with no address when «$_add» is tapped', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, _list(_three));

      // Act
      await tapOn(tester, addButton);

      // Assert
      expect(forms, [null]);
    });

    testWidgets('should open the form on the address when «$_edit» is tapped', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, _list(_three));

      // Act
      await tapInMenu(tester, _home, _edit);

      // Assert
      expect(forms, [_home]);
    });

    testWidgets('should open the form on the address when «$_addLocation» is '
        'tapped', (tester) async {
      // Arrange
      await openOn(tester, _list(_three));

      // Act
      await tapOn(tester, find.text(_addLocation));

      // Assert
      expect(forms, [_work]);
    });

    testWidgets('should open the form on the new text when the address changed '
        'while its menu was open', (tester) async {
      // Arrange
      final changed = _address(
        _home.id,
        const HomeLabel(),
        description: 'خلف مدرسة الشهيد',
      );
      final changes = StreamController<AddressesState>();
      addTearDown(changes.close);
      await openOn(tester, _list(_three), changes: changes.stream);
      await openMenu(tester, _home);
      changes.add(_list([changed, _work, _family]));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(_edit));
      await tester.pumpAndSettle();

      // Assert
      expect(forms, [changed]);
    });

    testWidgets('should open one form when «$_add» is tapped twice', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, _list(_three));

      // Act
      await tester.tap(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Assert
      expect(forms, [null]);
    });

    testWidgets('should open the form again when the first one was closed', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, _list(_three));
      await tapOn(tester, addButton);
      await close(tester, _formKey);

      // Act
      await tapOn(tester, addButton);

      // Assert
      expect(forms, [null, null]);
    });

    testWidgets('should ask a guest for the account before the form when '
        '«$_add» is tapped', (tester) async {
      // Arrange
      await openOn(tester, guest, auth: const AuthGuest());

      // Act
      await tapOn(tester, addButton);

      // Assert
      expect(find.byKey(_gateKey), findsOneWidget);
      expect(forms, isEmpty);
    });

    testWidgets('should open the form when the guest signed in', (
      tester,
    ) async {
      // Arrange
      await openOn(tester, guest, auth: const AuthGuest());
      await tapOn(tester, addButton);

      // Act
      await close(tester, _gateKey, true);

      // Assert
      expect(forms, [null]);
    });

    testWidgets('should stay on the empty view when the guest closed the sign '
        'in', (tester) async {
      // Arrange
      await openOn(tester, guest, auth: const AuthGuest());
      await tapOn(tester, addButton);

      // Act
      await close(tester, _gateKey, false);

      // Assert
      expect(forms, isEmpty);
      expect(find.text(_emptyTitle), findsOneWidget);
    });
  });

  group('AddressesPage limit', () {
    bool isEnabled(WidgetTester tester) =>
        tester.widget<HikaButton>(addButton).onPressed != null;

    testWidgets('should say the limit over a disabled button when there are 5 '
        'of 5', (tester) async {
      // Act
      await openOn(tester, _list(_five));

      // Assert
      expect(isEnabled(tester), isFalse);
      expect(
        tester.getRect(addButton).top,
        tester.getRect(find.text(_limit5)).bottom + 8,
      );
    });

    testWidgets('should say the number of the config when it is not 5', (
      tester,
    ) async {
      // Act
      await openOn(
        tester,
        _list([_home, _work]),
        config: _config(maxAddresses: 2),
      );

      // Assert
      expect(find.text(_limit2), findsOneWidget);
      expect(isEnabled(tester), isFalse);
    });

    testWidgets('should have the button alone when there is room for one '
        'more', (tester) async {
      // Act
      await openOn(tester, _list(_five.sublist(1)));

      // Assert
      expect(find.textContaining(_limitPart), findsNothing);
      expect(isEnabled(tester), isTrue);
    });

    for (final (name, config) in [
      ('the config has no number', _config(maxAddresses: null)),
      ('the config is not here', const AppConfigInitial()),
    ]) {
      testWidgets('should never disable the button when $name', (tester) async {
        // Act
        await openOn(tester, _list(_five), config: config);

        // Assert
        expect(find.textContaining(_limitPart), findsNothing);
        expect(isEnabled(tester), isTrue);
      });
    }
  });

  group('AddressesPage delete', () {
    for (final (name, address, wasCurrent) in [
      ('the current address', _home, true),
      ('another address', _family, false),
    ]) {
      testWidgets('should send wasCurrent $wasCurrent when $name is deleted', (
        tester,
      ) async {
        // Arrange
        await openOn(tester, _list(_three), place: _placeOf(_home));

        // Act
        await tapInMenu(tester, address, _delete);

        // Assert
        verify(
          () => addressesBloc.add(
            AddressDeleteRequested(id: address.id, wasCurrent: wasCurrent),
          ),
        ).called(1);
      });
    }

    testWidgets('should delete nothing when the address went while its menu '
        'was open', (tester) async {
      // Arrange
      final changes = StreamController<AddressesState>();
      addTearDown(changes.close);
      await openOn(tester, _list(_three), changes: changes.stream);
      await openMenu(tester, _home);
      changes.add(_list([_work, _family]));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(_delete));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => addressesBloc.add(any()));
    });
  });

  group('AddressesPage with the real blocs', () {
    late StreamController<ApiResult<AddressList>> lists;
    late _MockDeleteAddress mockDelete;
    late AddressesBloc realAddresses;

    Future<void> serverSends(WidgetTester tester, List<Address> addresses) {
      lists.add(
        ApiSuccess(AddressList(addresses: addresses, isFromServer: true)),
      );
      return tester.pumpAndSettle();
    }

    /// The server answers the deletes when the completer completes.
    Completer<ApiResult<void>> deleteWaits() {
      final answer = Completer<ApiResult<void>>();
      when(() => mockDelete(any())).thenAnswer((_) => answer.future);
      return answer;
    }

    /// Signed in with [addresses], and [place] as the delivery place. The blocs
    /// are made in the test, so their events run on the test clock.
    Future<void> start(
      WidgetTester tester,
      List<Address> addresses, {
      DeliveryPlace place = const NoPlace(),
      double bottomInset = 0,
    }) async {
      lists = StreamController.broadcast();
      addTearDown(() => unawaited(lists.close()));
      mockDelete = _MockDeleteAddress();
      when(() => mockDelete(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      final save = _MockSaveAddress();
      when(() => save(any())).thenAnswer((_) async => const ApiSuccess(null));
      final watchAddresses = _MockWatchAddresses();
      when(() => watchAddresses(_uid)).thenAnswer((_) => lists.stream);
      final watchAreas = _MockWatchDeliveryAreas();
      when(watchAreas.call)
          .thenAnswer((_) => Stream.value(const ApiSuccess([_station])));
      final load = _MockLoadDeliveryPlace();
      when(() => load(_uid)).thenAnswer((_) async => ApiSuccess(place));
      final savePlace = _MockSaveDeliveryPlace();
      when(() => savePlace(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      realAddresses = AddressesBloc(
        watchAddresses,
        watchAreas,
        _MockStartAreasSync(),
        mockDelete,
        save,
      )..add(const AddressesUserChanged(_uid));
      final realPlace = DeliveryPlaceBloc(
        load,
        savePlace,
        watchAreas,
        watchAddresses,
      )..add(const DeliveryPlaceUserChanged(_uid));
      // Not awaited: the pumped clock is gone by then.
      addTearDown(() {
        unawaited(realAddresses.close());
        unawaited(realPlace.close());
      });
      await open(
        tester,
        addresses: realAddresses,
        place: realPlace,
        bottomInset: bottomInset,
        settles: false,
      );
      await serverSends(tester, addresses);
      expect(find.byType(AddressCard), findsNWidgets(addresses.length));
    }

    Finder inSnackbar(String text) =>
        find.descendant(of: find.byType(SnackBar), matching: find.text(text));

    testWidgets('should drop the card before the answer when it is deleted', (
      tester,
    ) async {
      // Arrange
      await start(tester, _three);
      deleteWaits();

      // Act
      await tapInMenu(tester, _home, _delete);

      // Assert
      expect(cardOf(_home), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should still choose another card when a delete is running', (
      tester,
    ) async {
      // Arrange
      await start(tester, _three, place: _placeOf(_home));
      deleteWaits();
      await tapInMenu(tester, _home, _delete);

      // Act
      await choose(tester, _work);

      // Assert
      expect(inCard(_work, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should allow a new address when one of 5 is deleted', (
      tester,
    ) async {
      // Arrange
      await start(tester, _five);
      deleteWaits();

      // Act
      await tapInMenu(tester, _home, _delete);

      // Assert
      expect(tester.widget<HikaButton>(addButton).onPressed, isNotNull);
      expect(find.textContaining(_limitPart), findsNothing);
    });

    testWidgets('should have the card back in its place with its badge when '
        'the delete of the current address fails', (tester) async {
      // Arrange
      await start(tester, _three, place: _placeOf(_home));
      final answer = deleteWaits();
      await tapInMenu(tester, _home, _delete);

      // Act
      answer.complete(const ApiFailure(ServerFailure()));
      await tester.pumpAndSettle();

      // Assert
      final first = tester.widget<AddressCard>(find.byType(AddressCard).first);
      expect((first.saved.address, first.isCurrent), (_home, true));
      expect(inSnackbar(_deleteFailed), findsOneWidget);
    });

    testWidgets('should have no badge when the current address is deleted', (
      tester,
    ) async {
      // Arrange
      await start(tester, _three, place: _placeOf(_home));

      // Act
      await tapInMenu(tester, _home, _delete);
      await serverSends(tester, [_work, _family]);

      // Assert
      expect(find.byType(HikaBadge), findsNothing);
      expect(inSnackbar(_deleted), findsOneWidget);
    });

    testWidgets('should show the message over the fixed button when an address '
        'is deleted', (tester) async {
      // Arrange
      await start(tester, _three);

      // Act
      await tapInMenu(tester, _home, _delete);

      // Assert
      expect(
        tester.getRect(inSnackbar(_undo)).bottom,
        lessThan(tester.getRect(addButton).top),
      );
    });

    testWidgets('should show the message between the empty view and the bar of '
        'the phone when the last address is deleted', (tester) async {
      // Arrange
      await start(tester, [_home], bottomInset: 48);

      // Act
      await tapInMenu(tester, _home, _delete);

      // Assert
      final undo = tester.getRect(inSnackbar(_undo));
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(undo.top, greaterThan(tester.getRect(addButton).bottom));
      expect(undo.bottom, lessThan(640 - 48));
    });

    testWidgets('should have the current card again when «$_undo» is tapped on '
        'the empty view', (tester) async {
      // Arrange
      await start(tester, [_home], place: _placeOf(_home));
      await tapInMenu(tester, _home, _delete);
      await serverSends(tester, []);

      // Act
      await tester.tap(inSnackbar(_undo));
      await tester.pumpAndSettle();
      await serverSends(tester, [_home]);

      // Assert
      expect(inCard(_home, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should keep the cards when the connection goes', (
      tester,
    ) async {
      // Arrange
      await start(tester, _three);

      // Act
      lists.add(const ApiFailure(NetworkFailure()));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AddressCard), findsNWidgets(3));
      expect(find.text(_offlineTitle), findsNothing);
    });

    testWidgets('should show the empty view when the session ends', (
      tester,
    ) async {
      // Arrange
      await start(tester, _three);

      // Act
      realAddresses.add(const AddressesUserChanged(null));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AddressCard), findsNothing);
      expect(find.text(_emptyTitle), findsOneWidget);
    });
  });

  group('AddressesPage layout', () {
    testWidgets('should end the list over the button when 5 cards are '
        'scrolled', (tester) async {
      // Arrange
      await openOn(tester, _list(_five));
      final last = cardOf(_grandpa);
      final limit = tester.getRect(find.text(_limit5));
      expect(tester.getRect(last).bottom, greaterThan(limit.top));

      // Act
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getRect(last).bottom + 24, lessThanOrEqualTo(limit.top));
    });

    testWidgets('should keep the button over the bar of the phone when it has '
        'one', (tester) async {
      // Act
      await openOn(tester, _list(_three), bottomInset: 48);

      // Assert
      expect(tester.getRect(addButton).bottom, 640 - 48 - 10);
    });

    testWidgets('should end the empty view over the bar of the phone when it '
        'scrolls', (tester) async {
      // Arrange
      await openOn(
        tester,
        _status(ViewStatus.empty),
        size: const Size(360, 400),
        bottomInset: 48,
      );

      // Act
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getRect(addButton).bottom, lessThanOrEqualTo(400 - 48));
    });

    for (final (name, state) in [
      ('the list', _list(_five)),
      for (final status in [
        ViewStatus.loading,
        ViewStatus.empty,
        ViewStatus.offlineEmpty,
        ViewStatus.error,
      ])
        (status.name, _status(status)),
    ]) {
      testWidgets('should not overflow when the font is at 130 % and it shows '
          '$name', (tester) async {
        // Act
        await openOn(tester, state, place: _placeOf(_home), textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}

/// Stands for the address form. Calls [onOpened] once.
class _Form extends StatefulWidget {
  const _Form(this.onOpened);

  final VoidCallback onOpened;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  @override
  void initState() {
    super.initState();
    widget.onOpened();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(key: _formKey);
}
