import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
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
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_addresses_bloc.dart';
import '../../../helpers/mock_app_config_bloc.dart';
import '../../../helpers/mock_delivery_place_bloc.dart';

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockDeleteAddress extends Mock implements DeleteAddress {}

class _MockSaveAddress extends Mock implements SaveAddress {}

class _MockLoadDeliveryPlace extends Mock implements LoadDeliveryPlace {}

class _MockSaveDeliveryPlace extends Mock implements SaveDeliveryPlace {}

typedef _Lists = StreamController<ApiResult<AddressList>>;

const _deletedText = 'تم حذف العنوان';
const _deleteFailedText = 'تعذر حذف العنوان';
const _restoreFailedText = 'تعذر استرجاع العنوان';
const _offlineText = 'لا يوجد اتصال بالإنترنت';
const _undoText = 'تراجع';
const _retryText = 'إعادة المحاولة';

const _homePlace = AddressPlace(addressId: 'home', areaId: 'area1');
const _workPlace = AddressPlace(addressId: 'work', areaId: 'area2');

final _home = _address('home', areaId: 'area1');
final _work = _address('work', areaId: 'area2');

Address _address(String id, {required String areaId}) => Address(
  id: id,
  label: const HomeLabel(),
  areaId: areaId,
  description: 'بجوار مسجد النور',
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

DeletedAddress _deletedHome({String uid = 'u1', bool wasCurrent = true}) =>
    DeletedAddress(uid: uid, address: _home, wasCurrent: wasCurrent);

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

  Future<void> pumpListener(
    WidgetTester tester, {
    required AddressesBloc addressesBloc,
    required DeliveryPlaceBloc placeBloc,
    int? maxAddresses = 5,
  }) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AddressesBloc>.value(value: addressesBloc),
          BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(
              initial: AppConfigLoaded(
                AppConfig(
                  minSupportedVersion: '1.0.0',
                  latestVersion: '1.0.0',
                  isUnderMaintenance: false,
                  maxAddresses: maxAddresses,
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: HikaTheme.light(),
          home: const AddressesNoticeListener(
            child: Scaffold(body: SizedBox.expand()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inSnackbar(String text) =>
      find.descendant(of: find.byType(SnackBar), matching: find.text(text));

  group('showAddressesNotice', () {
    late StreamController<AddressesState> changes;
    late MockAddressesBloc addressesBloc;
    late MockDeliveryPlaceBloc placeBloc;

    setUp(() {
      changes = StreamController<AddressesState>();
      addTearDown(changes.close);
      addressesBloc = mockAddressesBloc(changes: changes.stream);
      placeBloc = mockDeliveryPlaceBloc();
    });

    Future<void> show(
      WidgetTester tester,
      AddressesNotice notice, {
      int? maxAddresses = 5,
    }) async {
      await pumpListener(
        tester,
        addressesBloc: addressesBloc,
        placeBloc: placeBloc,
        maxAddresses: maxAddresses,
      );
      changes.add(AddressesState(uid: 'u1', notice: notice));
      await tester.pumpAndSettle();
    }

    const deleteFailed = AddressDeleteFailedNotice(
      1,
      id: 'home',
      wasCurrent: true,
      isOffline: false,
    );
    const deleteOffline = AddressDeleteFailedNotice(
      1,
      id: 'home',
      wasCurrent: true,
      isOffline: true,
    );

    AddressRestoreFailedNotice restoreFailed(RestoreFailure reason) =>
        AddressRestoreFailedNotice(1, _deletedHome(), reason: reason);

    final withAction = [
      (
        name: 'the address is deleted',
        notice: AddressDeletedNotice(1, _deletedHome()),
        text: _deletedText,
        action: _undoText,
        event: AddressRestoreRequested(_deletedHome()),
      ),
      (
        name: 'the delete failed',
        notice: deleteFailed,
        text: _deleteFailedText,
        action: _retryText,
        event: const AddressDeleteRequested(id: 'home', wasCurrent: true),
      ),
      (
        name: 'the delete failed with no connection',
        notice: deleteOffline,
        text: _offlineText,
        action: _retryText,
        event: const AddressDeleteRequested(id: 'home', wasCurrent: true),
      ),
      (
        name: 'the restore failed',
        notice: restoreFailed(RestoreFailure.other),
        text: _restoreFailedText,
        action: _retryText,
        event: AddressRestoreRequested(_deletedHome()),
      ),
      (
        name: 'the restore failed with no connection',
        notice: restoreFailed(RestoreFailure.offline),
        text: _offlineText,
        action: _retryText,
        event: AddressRestoreRequested(_deletedHome()),
      ),
    ];

    for (final (:name, :notice, :text, :action, :event) in withAction) {
      testWidgets('should show «$text» with «$action» when $name', (
        tester,
      ) async {
        await show(tester, notice);

        expect(inSnackbar(text), findsOneWidget);
        expect(inSnackbar(action), findsOneWidget);
      });

      testWidgets('should send one $event when «$action» is tapped twice and '
          '$name', (tester) async {
        // Arrange
        await show(tester, notice);

        // Act
        await tester.tap(inSnackbar(action));
        await tester.tap(inSnackbar(action), warnIfMissed: false);
        await tester.pumpAndSettle();

        // Assert
        verify(() => addressesBloc.add(event)).called(1);
        verifyNever(() => addressesBloc.add(any()));
      });
    }

    final withoutAction = [
      (
        name: 'the limit with the number of the config',
        reason: RestoreFailure.limit,
        maxAddresses: 5,
        text: 'الحد الأقصى 5 عناوين ويمكن حذف عنوان قديم لإضافة جديد',
      ),
      (
        name: 'a failed restore for the limit',
        reason: RestoreFailure.limit,
        maxAddresses: null,
        text: _restoreFailedText,
      ),
      (
        name: 'the taken name',
        reason: RestoreFailure.nameTaken,
        maxAddresses: 5,
        text: 'هذا الاسم مستخدم لعنوان آخر',
      ),
    ];

    for (final (:name, :reason, :maxAddresses, :text) in withoutAction) {
      testWidgets('should say $name with no retry when the restore is refused '
          'and the config has ${maxAddresses ?? 'no number'}', (tester) async {
        await show(tester, restoreFailed(reason), maxAddresses: maxAddresses);

        expect(inSnackbar(text), findsOneWidget);
        expect(inSnackbar(_retryText), findsNothing);
      });
    }

    testWidgets('should show nothing when the address is restored', (
      tester,
    ) async {
      await show(tester, AddressRestoredNotice(1, _deletedHome()));

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should retry the delete as of the current address when it was '
        'chosen after the failure', (tester) async {
      // Arrange
      placeBloc = mockDeliveryPlaceBloc(
        initial: const DeliveryPlaceState(
          uid: 'u1',
          isReady: true,
          place: _homePlace,
        ),
      );
      await show(
        tester,
        const AddressDeleteFailedNotice(
          1,
          id: 'home',
          wasCurrent: false,
          isOffline: false,
        ),
      );

      // Act
      await tester.tap(inSnackbar(_retryText));

      // Assert
      verify(
        () => addressesBloc.add(
          const AddressDeleteRequested(id: 'home', wasCurrent: true),
        ),
      ).called(1);
    });
  });

  group('AddressesNoticeListener restored address', () {
    Future<MockDeliveryPlaceBloc> restore(
      WidgetTester tester, {
      required DeletedAddress deleted,
      required DeliveryPlaceState place,
    }) async {
      final placeBloc = mockDeliveryPlaceBloc(initial: place);
      await pumpListener(
        tester,
        addressesBloc: mockAddressesBloc(
          changes: Stream.value(
            AddressesState(
              uid: 'u1',
              notice: AddressRestoredNotice(1, deleted),
            ),
          ),
        ),
        placeBloc: placeBloc,
      );
      return placeBloc;
    }

    testWidgets('should choose it when it was current and there is no place', (
      tester,
    ) async {
      final placeBloc = await restore(
        tester,
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(uid: 'u1', isReady: true),
      );

      verify(() => placeBloc.add(const DeliveryPlaceChosen(_homePlace)))
          .called(1);
    });

    testWidgets('should choose it when it was current and still is', (
      tester,
    ) async {
      final placeBloc = await restore(
        tester,
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(
          uid: 'u1',
          isReady: true,
          place: _homePlace,
        ),
      );

      verify(() => placeBloc.add(const DeliveryPlaceChosen(_homePlace)))
          .called(1);
    });

    final ignored = [
      (
        name: 'it was not current',
        deleted: _deletedHome(wasCurrent: false),
        place: const DeliveryPlaceState(uid: 'u1', isReady: true),
      ),
      (
        name: 'another address is the place',
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(
          uid: 'u1',
          isReady: true,
          place: _workPlace,
        ),
      ),
      (
        name: 'an area is the place',
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(
          uid: 'u1',
          isReady: true,
          place: AreaPlace('area1'),
        ),
      ),
      (
        name: 'the place is of another account',
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(uid: 'u2', isReady: true),
      ),
      (
        name: 'the stored place is not read yet',
        deleted: _deletedHome(),
        place: const DeliveryPlaceState(uid: 'u1'),
      ),
    ];

    for (final (:name, :deleted, :place) in ignored) {
      testWidgets('should choose nothing when $name', (tester) async {
        final placeBloc = await restore(tester, deleted: deleted, place: place);

        verifyNever(() => placeBloc.add(any()));
      });
    }
  });

  group('AddressesNoticeListener with the real blocs', () {
    late _MockDeleteAddress mockDelete;
    late _MockSaveAddress mockSave;
    late AddressesBloc addressesBloc;
    late DeliveryPlaceBloc placeBloc;

    // Each bloc listens by itself, so the test decides who is behind.
    late List<_Lists> addressesLists;
    late List<_Lists> placeLists;

    WatchAddresses watchInto(List<_Lists> lists) {
      final watch = _MockWatchAddresses();
      when(() => watch(any())).thenAnswer((_) {
        lists.add(_Lists());
        return lists.last.stream;
      });
      return watch;
    }

    Future<void> sendToAddresses(WidgetTester tester, List<Address> list) {
      addressesLists.last.add(
        ApiSuccess(AddressList(addresses: list, isFromServer: true)),
      );
      return tester.pumpAndSettle();
    }

    Future<void> sendToPlace(WidgetTester tester, List<Address> list) {
      placeLists.last.add(
        ApiSuccess(AddressList(addresses: list, isFromServer: true)),
      );
      return tester.pumpAndSettle();
    }

    Future<void> sendToBoth(WidgetTester tester, List<Address> list) async {
      await sendToAddresses(tester, list);
      await sendToPlace(tester, list);
    }

    Future<void> signIn(WidgetTester tester, String uid) {
      placeBloc.add(DeliveryPlaceUserChanged(uid));
      addressesBloc.add(AddressesUserChanged(uid));
      return tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, DeliveryPlace place) {
      placeBloc.add(DeliveryPlaceChosen(place));
      return tester.pumpAndSettle();
    }

    Future<void> delete(WidgetTester tester, {bool wasCurrent = true}) {
      addressesBloc.add(
        AddressDeleteRequested(id: 'home', wasCurrent: wasCurrent),
      );
      return tester.pumpAndSettle();
    }

    Future<void> tapAction(WidgetTester tester, String text) async {
      await tester.tap(inSnackbar(text));
      await tester.pumpAndSettle();
    }

    /// Signed in with home and work, and home as the place. The blocs are made
    /// in the test and not in `setUp`, so their events run on the test clock.
    Future<void> start(WidgetTester tester) async {
      mockDelete = _MockDeleteAddress();
      mockSave = _MockSaveAddress();
      when(() => mockDelete(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      when(() => mockSave(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      final watchAreas = _MockWatchDeliveryAreas();
      when(
        () => watchAreas(),
      ).thenAnswer((_) => const Stream<ApiResult<List<DeliveryArea>>>.empty());
      final load = _MockLoadDeliveryPlace();
      when(() => load(any()))
          .thenAnswer((_) async => const ApiSuccess(_homePlace));
      when(() => load('u2'))
          .thenAnswer((_) async => const ApiSuccess(NoPlace()));
      final savePlace = _MockSaveDeliveryPlace();
      when(() => savePlace(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      addressesLists = [];
      placeLists = [];
      addressesBloc = AddressesBloc(
        watchInto(addressesLists),
        watchAreas,
        _MockStartAreasSync(),
        mockDelete,
        mockSave,
      );
      placeBloc = DeliveryPlaceBloc(
        load,
        savePlace,
        watchAreas,
        watchInto(placeLists),
      );
      // Not awaited: the pumped clock is gone by then.
      addTearDown(() {
        unawaited(addressesBloc.close());
        unawaited(placeBloc.close());
      });
      await pumpListener(
        tester,
        addressesBloc: addressesBloc,
        placeBloc: placeBloc,
      );
      await signIn(tester, 'u1');
      await sendToBoth(tester, [_home, _work]);
      expect(placeBloc.state.place, _homePlace);
    }

    testWidgets('should have no place when the current address is deleted', (
      tester,
    ) async {
      await start(tester);

      await delete(tester);
      await sendToBoth(tester, [_work]);

      expect(inSnackbar(_deletedText), findsOneWidget);
      expect(placeBloc.state.place, const NoPlace());
    });

    testWidgets(
      'should make the address current again when «تراجع» comes after '
      'the lists dropped it',
      (tester) async {
        // Arrange
        await start(tester);
        await delete(tester);
        await sendToBoth(tester, [_work]);

        // Act
        await tapAction(tester, _undoText);

        // Assert
        expect(placeBloc.state.place, _homePlace);
      },
    );

    testWidgets('should keep the restored address current when the lists have '
        'it again', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await sendToBoth(tester, [_work]);
      await tapAction(tester, _undoText);

      // Act
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _homePlace);
      expect(placeBloc.state.address, _home);
    });

    testWidgets('should keep the restored address current when a late list '
        'still drops it and the place is first to know', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);

      // Act
      await sendToPlace(tester, [_work]);
      await sendToAddresses(tester, [_work]);
      final placeBetweenLists = placeBloc.state.place;
      await sendToPlace(tester, [_home, _work]);
      await sendToAddresses(tester, [_home, _work]);

      // Assert
      expect(placeBetweenLists, _homePlace);
      expect(placeBloc.state.place, _homePlace);
      expect(placeBloc.state.address, _home);
    });

    testWidgets('should end with the restored address current when a late list '
        'still drops it and the place is last to know', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);

      // Act
      await sendToBoth(tester, [_work]);
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _homePlace);
      expect(placeBloc.state.address, _home);
    });

    testWidgets('should keep the restored address current when no list ever '
        'drops it', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);

      // Act
      await tapAction(tester, _undoText);
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _homePlace);
    });

    testWidgets('should have no place when the restored address is deleted '
        'again', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);

      // Act
      await delete(tester);
      await sendToBoth(tester, [_work]);

      // Assert
      expect(placeBloc.state.place, const NoPlace());
    });

    testWidgets('should have no place when the restored address is deleted '
        'again and the list drops it before the answer', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);
      final answer = Completer<ApiResult<void>>();
      when(() => mockDelete(any())).thenAnswer((_) => answer.future);

      // Act
      await delete(tester);
      await sendToPlace(tester, [_work]);
      await sendToAddresses(tester, [_work]);
      answer.complete(const ApiSuccess(null));
      await tester.pumpAndSettle();

      // Assert
      expect(placeBloc.state.place, const NoPlace());
    });

    testWidgets('should keep another place when it was chosen before the '
        'restore', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await sendToBoth(tester, [_work]);
      await choose(tester, _workPlace);

      // Act
      await tapAction(tester, _undoText);
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _workPlace);
    });

    testWidgets('should keep another place when it was chosen while the '
        'restore runs', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await sendToBoth(tester, [_work]);
      final answer = Completer<ApiResult<void>>();
      when(() => mockSave(any())).thenAnswer((_) => answer.future);
      await tapAction(tester, _undoText);

      // Act
      await choose(tester, _workPlace);
      answer.complete(const ApiSuccess(null));
      await tester.pumpAndSettle();

      // Assert
      expect(placeBloc.state.place, _workPlace);
    });

    testWidgets('should keep another place when it was chosen between the '
        'restore and the late lists', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);

      // Act
      await choose(tester, _workPlace);
      await sendToBoth(tester, [_work]);
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _workPlace);
    });

    testWidgets('should not move the place when the restored address was not '
        'current', (tester) async {
      // Arrange
      await start(tester);
      await choose(tester, _workPlace);
      await delete(tester, wasCurrent: false);
      await sendToBoth(tester, [_work]);

      // Act
      await tapAction(tester, _undoText);
      await sendToBoth(tester, [_home, _work]);

      // Assert
      expect(placeBloc.state.place, _workPlace);
    });

    testWidgets('should make the address current again when the first restore '
        'failed and the retry works', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await sendToBoth(tester, [_work]);
      when(() => mockSave(any()))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));
      await tapAction(tester, _undoText);
      when(() => mockSave(any()))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      await tapAction(tester, _retryText);

      // Assert
      expect(placeBloc.state.place, _homePlace);
    });

    testWidgets('should leave the place as it was when the delete fails', (
      tester,
    ) async {
      // Arrange
      await start(tester);
      when(() => mockDelete(any()))
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      // Act
      await delete(tester);

      // Assert
      expect(inSnackbar(_deleteFailedText), findsOneWidget);
      expect(placeBloc.state.place, _homePlace);
    });

    testWidgets(
      'should restore and choose nothing when «تراجع» is tapped under '
      'another account',
      (tester) async {
        // Arrange
        await start(tester);
        await delete(tester);
        await signIn(tester, 'u2');
        await sendToBoth(tester, []);

        // Act
        await tapAction(tester, _undoText);

        // Assert
        verifyNever(() => mockSave(any()));
        expect(placeBloc.state.place, const NoPlace());
      },
    );

    testWidgets('should delete nothing when «إعادة المحاولة» is tapped under '
        'another account', (tester) async {
      // Arrange
      await start(tester);
      when(() => mockDelete(any()))
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));
      await delete(tester);
      clearInteractions(mockDelete);
      await signIn(tester, 'u2');
      await sendToBoth(tester, [_work]);

      // Act
      await tapAction(tester, _retryText);

      // Assert
      verifyNever(() => mockDelete(any()));
    });

    testWidgets('should choose nothing when the account changed between the '
        'restore and the late lists', (tester) async {
      // Arrange
      await start(tester);
      await delete(tester);
      await tapAction(tester, _undoText);

      // Act
      await signIn(tester, 'u2');
      await sendToBoth(tester, [_home]);

      // Assert
      expect(placeBloc.state.place, const NoPlace());
    });
  });
}
