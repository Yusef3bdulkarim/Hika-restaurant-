import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/delete_address.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockDeleteAddress extends Mock implements DeleteAddress {}

class _MockSaveAddress extends Mock implements SaveAddress {}

typedef _AddressesController = StreamController<ApiResult<AddressList>>;
typedef _AreasController = StreamController<ApiResult<List<DeliveryArea>>>;

DeliveryArea _area(String id, {int fee = 25, bool isOpen = true}) =>
    DeliveryArea(
      id: id,
      name: 'منطقة $id',
      group: AreaGroup.city,
      fee: FixedFee(amount: fee, minutes: 45),
      isOpen: isOpen,
      center: const GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    );

Address _address(String id, {String areaId = 'area1'}) => Address(
  id: id,
  label: const HomeLabel(),
  areaId: areaId,
  description: 'بجوار مسجد النور',
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

void main() {
  setUpAll(
    () => registerFallbackValue((
      draft: const AddressDraft(
        id: '',
        label: HomeLabel(),
        areaId: '',
        description: '',
        location: null,
      ),
      restoreCreatedAt: null as DateTime?,
    )),
  );

  late _MockWatchAddresses mockWatchAddresses;
  late _MockWatchDeliveryAreas mockWatchAreas;
  late _MockStartAreasSync mockStartSync;
  late _MockDeleteAddress mockDelete;
  late _MockSaveAddress mockSave;

  // One for each time the bloc listens, in order. They are sync, so a list
  // sent right after an event waits behind it in the queue of the bloc.
  late List<_AddressesController> addresses;
  late List<_AreasController> areas;

  // One for each call to the server, in order: the test gives the answers.
  late List<Completer<ApiResult<void>>> deletes;
  late List<Completer<ApiResult<void>>> saves;

  late AddressesBloc bloc;
  late List<AddressesState> states;

  const uid = 'u1';
  const otherUid = 'u2';
  const initial = AddressesState();
  const guest = AddressesState(status: ViewStatus.empty);
  const loading = AddressesState(uid: uid, status: ViewStatus.loading);
  const empty = AddressesState(uid: uid, status: ViewStatus.empty);
  const error = AddressesState(uid: uid, status: ViewStatus.error);
  const offline = AddressesState(uid: uid, status: ViewStatus.offlineEmpty);

  final home = _address('home');
  final work = _address('work', areaId: 'area2');
  final area1 = _area('area1');
  final area2 = _area('area2');

  setUp(() {
    mockWatchAddresses = _MockWatchAddresses();
    mockWatchAreas = _MockWatchDeliveryAreas();
    mockStartSync = _MockStartAreasSync();
    addresses = [];
    areas = [];
    when(() => mockWatchAddresses(any())).thenAnswer((_) {
      addresses.add(_AddressesController(sync: true));
      return addresses.last.stream;
    });
    when(() => mockWatchAreas()).thenAnswer((_) {
      areas.add(_AreasController(sync: true));
      return areas.last.stream;
    });
    when(() => mockStartSync()).thenReturn(null);
    mockDelete = _MockDeleteAddress();
    mockSave = _MockSaveAddress();
    deletes = [];
    saves = [];
    when(() => mockDelete(any())).thenAnswer((_) {
      deletes.add(Completer());
      return deletes.last.future;
    });
    when(() => mockSave(any())).thenAnswer((_) {
      saves.add(Completer());
      return saves.last.future;
    });
    bloc = AddressesBloc(
      mockWatchAddresses,
      mockWatchAreas,
      mockStartSync,
      mockDelete,
      mockSave,
    );
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  /// The state with [list], each address with its area.
  AddressesState shown(
    List<(Address, PlaceArea)> list, {
    String of = uid,
    AddressesNotice? notice,
  }) => AddressesState(
    uid: of,
    status: ViewStatus.success,
    addresses: [
      for (final (address, area) in list)
        SavedAddress(address: address, area: area),
    ],
    notice: notice,
  );

  Future<void> send(AddressesEvent event) {
    bloc.add(event);
    return pumpEventQueue();
  }

  Future<void> signIn([String id = uid]) => send(AddressesUserChanged(id));

  ApiResult<AddressList> listOf(List<Address> list, {bool fromServer = true}) =>
      ApiSuccess(AddressList(addresses: list, isFromServer: fromServer));

  Future<void> sendAddresses(List<Address> list, {bool fromServer = true}) {
    addresses.last.add(listOf(list, fromServer: fromServer));
    return pumpEventQueue();
  }

  Future<void> failAddresses(Failure failure) {
    addresses.last.add(ApiFailure(failure));
    return pumpEventQueue();
  }

  Future<void> sendAreas(List<DeliveryArea> list) {
    areas.last.add(ApiSuccess(list));
    return pumpEventQueue();
  }

  Future<void> failAreas() {
    areas.last.add(const ApiFailure(ServerFailure()));
    return pumpEventQueue();
  }

  /// Signed in, with the home address in an open area. The states so far are
  /// dropped.
  Future<void> startShown() async {
    await signIn();
    await sendAreas([area1]);
    await sendAddresses([home]);
    states.clear();
  }

  /// Signed in, and the first read failed. The states so far are dropped.
  Future<void> startFailed(Failure failure) async {
    await signIn();
    await failAddresses(failure);
    states.clear();
  }

  const ok = ApiSuccess<void>(null);

  Future<void> answer(Completer<ApiResult<void>> call, ApiResult<void> result) {
    call.complete(result);
    return pumpEventQueue();
  }

  /// Signed in, with [list] and no areas yet. The states so far are dropped.
  Future<void> startWith(List<Address> list) async {
    await signIn();
    await sendAddresses(list);
    states.clear();
  }

  List<String> idsOf(AddressesState state) => [
    for (final saved in state.addresses) saved.address.id,
  ];

  List<AddressesNotice> notices() => [
    for (final state in states) ?state.notice,
  ];

  Future<void> delete(String id, {bool wasCurrent = false}) =>
      send(AddressDeleteRequested(id: id, wasCurrent: wasCurrent));

  DeletedAddress deletedOf(
    Address address, {
    String of = uid,
    bool wasCurrent = false,
  }) => DeletedAddress(uid: of, address: address, wasCurrent: wasCurrent);

  Future<void> restore(DeletedAddress deleted) =>
      send(AddressRestoreRequested(deleted));

  group('AddressesBloc', () {
    test('should be initial when the account is not known yet', () {
      expect(bloc.state, initial);
    });

    group('AddressesUserChanged', () {
      test('should be empty when there is no account', () async {
        await send(const AddressesUserChanged(null));

        expect(states, const [guest]);
      });

      test('should listen to nothing when there is no account', () async {
        await send(const AddressesUserChanged(null));

        verifyNever(() => mockWatchAddresses(any()));
        verifyNever(() => mockWatchAreas());
      });

      test('should emit loading then the addresses with their areas when the '
          'account signs in', () async {
        await signIn();
        await sendAreas([area1, area2]);
        await sendAddresses([home, work]);

        expect(states, [
          loading,
          shown([(home, AreaFound(area1)), (work, AreaFound(area2))]),
        ]);
      });

      test('should emit nothing when the account is the same', () async {
        await startShown();

        await signIn();

        expect(states, isEmpty);
        verify(() => mockWatchAddresses(uid)).called(1);
      });

      test('should drop the addresses at once when the account '
          'leaves', () async {
        await startShown();

        await send(const AddressesUserChanged(null));

        expect(states, const [guest]);
      });

      test('should cancel both lists when the account leaves', () async {
        await startShown();

        await send(const AddressesUserChanged(null));

        expect(addresses.single.hasListener, isFalse);
        expect(areas.single.hasListener, isFalse);
      });

      test('should drop the addresses at once when another account signs '
          'in', () async {
        await startShown();

        await signIn(otherUid);

        expect(states, const [
          AddressesState(uid: otherUid, status: ViewStatus.loading),
        ]);
      });

      test('should show the addresses of the other account when they '
          'arrive', () async {
        await startShown();
        await signIn(otherUid);
        states.clear();

        await sendAddresses([work]);

        verify(() => mockWatchAddresses(otherUid)).called(1);
        expect(states, [
          shown([(work, const AreaPending())], of: otherUid),
        ]);
      });

      test('should ignore the addresses of the old account when they come '
          'after the change', () async {
        await startShown();

        bloc.add(const AddressesUserChanged(otherUid));
        addresses.first.add(listOf([home, work]));
        await pumpEventQueue();

        expect(states, const [
          AddressesState(uid: otherUid, status: ViewStatus.loading),
        ]);
      });

      test('should ignore the areas of the old account when they come after '
          'the change', () async {
        await startShown();

        bloc.add(const AddressesUserChanged(otherUid));
        areas.first.add(ApiSuccess([area2]));
        await pumpEventQueue();
        await sendAddresses([work]);

        expect(bloc.state, shown([(work, const AreaPending())], of: otherUid));
      });
    });

    group('live addresses', () {
      test('should be empty when the account has no address', () async {
        await signIn();

        await sendAddresses(const []);

        expect(states, const [loading, empty]);
      });

      test('should show the copy on the phone when the server did not answer '
          'yet', () async {
        await signIn();

        await sendAddresses([home], fromServer: false);

        expect(bloc.state, shown([(home, const AreaPending())]));
      });

      test('should emit the new list when an address is added', () async {
        await startShown();

        await sendAddresses([home, work]);

        expect(states, [
          shown([(home, AreaFound(area1)), (work, const AreaMissing())]),
        ]);
      });

      test('should be empty when the last address goes', () async {
        await startShown();

        await sendAddresses(const []);

        expect(states, const [empty]);
      });

      test('should be offline when there is no connection and nothing is '
          'saved', () async {
        await signIn();

        await failAddresses(const NetworkFailure());

        expect(states, const [loading, offline]);
      });

      test('should show the addresses by itself when the server answers after '
          'no connection', () async {
        await startFailed(const NetworkFailure());

        await sendAddresses([home]);

        expect(states, [
          shown([(home, const AreaPending())]),
        ]);
      });

      test('should be an error when the read fails with nothing to '
          'show', () async {
        await signIn();

        await failAddresses(const ServerFailure());

        expect(states, const [loading, error]);
      });

      for (final failure in const [NetworkFailure(), ServerFailure()]) {
        test('should keep the addresses when a later read fails with '
            '$failure', () async {
          await startShown();

          await failAddresses(failure);

          expect(states, isEmpty);
        });
      }

      test('should stay empty when the connection goes after an empty '
          'list', () async {
        await signIn();
        await sendAddresses(const []);
        states.clear();

        await failAddresses(const NetworkFailure());

        expect(states, isEmpty);
      });
    });

    group('live areas', () {
      test('should give a pending area then the found one when the areas come '
          'after the addresses', () async {
        await signIn();
        await sendAddresses([home]);
        await sendAreas([area1]);

        expect(states, [
          loading,
          shown([(home, const AreaPending())]),
          shown([(home, AreaFound(area1))]),
        ]);
      });

      test('should stay loading when the areas come before the '
          'addresses', () async {
        await signIn();

        await sendAreas([area1]);

        expect(states, const [loading]);
      });

      test('should emit the new fee when the price of the area '
          'changes', () async {
        await startShown();
        final raised = _area('area1', fee: 30);

        await sendAreas([raised]);

        expect(states, [
          shown([(home, AreaFound(raised))]),
        ]);
      });

      test('should emit the closed area when it closes', () async {
        await startShown();
        final closed = _area('area1', isOpen: false);

        await sendAreas([closed]);

        expect(states, [
          shown([(home, AreaFound(closed))]),
        ]);
      });

      test('should give a missing area when the restaurant removes '
          'it', () async {
        await startShown();

        await sendAreas([area2]);

        expect(states, [
          shown([(home, const AreaMissing())]),
        ]);
      });

      test('should keep the addresses with a pending area when the areas '
          'fail', () async {
        await startShown();

        await failAreas();

        expect(states, [
          shown([(home, const AreaPending())]),
        ]);
      });
    });

    group('AddressesRetried', () {
      test('should emit loading then the addresses when the new read '
          'works', () async {
        await startFailed(const ServerFailure());

        await send(const AddressesRetried());
        await sendAddresses([home]);

        expect(states, [
          loading,
          shown([(home, const AreaPending())]),
        ]);
      });

      for (final (failure, failed) in const [
        (ServerFailure(), error),
        (NetworkFailure(), offline),
      ]) {
        test('should emit loading then the same state when $failure comes '
            'again', () async {
          await startFailed(failure);

          await send(const AddressesRetried());
          await failAddresses(failure);

          expect(states, [loading, failed]);
        });
      }

      test('should listen to the addresses again when it runs', () async {
        await startFailed(const ServerFailure());

        await send(const AddressesRetried());

        verify(() => mockWatchAddresses(uid)).called(2);
        expect(addresses.first.hasListener, isFalse);
        expect(addresses.last.hasListener, isTrue);
      });

      test('should start the areas again when it runs', () async {
        await startFailed(const ServerFailure());
        verifyNever(() => mockStartSync());

        await send(const AddressesRetried());

        verify(() => mockStartSync()).called(1);
      });

      test('should still follow the areas when the new read works', () async {
        await startFailed(const ServerFailure());
        await send(const AddressesRetried());
        await sendAddresses([home]);

        await sendAreas([area1]);

        expect(bloc.state, shown([(home, AreaFound(area1))]));
      });

      test('should do nothing when there is no account', () async {
        await send(const AddressesUserChanged(null));
        states.clear();

        await send(const AddressesRetried());

        expect(states, isEmpty);
        verifyNever(() => mockStartSync());
      });
    });

    group('AddressDeleteRequested', () {
      final school = _address('school');
      final all = [home, work, school];

      test('should drop the address with no notice when the server did not '
          'answer yet', () async {
        await startWith(all);

        await delete('work');

        expect(states, [
          shown([(home, const AreaPending()), (school, const AreaPending())]),
        ]);
        verify(() => mockDelete('work')).called(1);
      });

      for (final wasCurrent in [true, false]) {
        test('should give the deleted address when the server deletes it and '
            'wasCurrent is $wasCurrent', () async {
          await startWith([home, work]);
          await delete('work', wasCurrent: wasCurrent);
          states.clear();

          await answer(deletes.single, ok);

          expect(states, [
            shown(
              [(home, const AreaPending())],
              notice: AddressDeletedNotice(
                1,
                deletedOf(work, wasCurrent: wasCurrent),
              ),
            ),
          ]);
        });
      }

      test('should give one notice when the live list drops the address before '
          'the answer', () async {
        await startWith(all);
        await delete('work');

        await sendAddresses([home, school]);
        await answer(deletes.single, ok);

        expect(notices(), [AddressDeletedNotice(1, deletedOf(work))]);
      });

      test('should stay hidden when a live list still has the address before '
          'the answer', () async {
        await startWith([home, work]);
        await delete('work');

        await sendAddresses([home, work, school]);

        expect(idsOf(bloc.state), ['home', 'school']);
      });

      test('should stay hidden when a live list still has the address after '
          'the answer', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);

        await sendAddresses([home, work, school]);

        expect(idsOf(bloc.state), ['home', 'school']);
      });

      test('should stay hidden when the copy on the phone misses the address '
          'and the server still has it', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);

        await sendAddresses([home], fromServer: false);
        await sendAddresses([home, work]);

        expect(idsOf(bloc.state), ['home']);
      });

      test('should show the address when the live list has it again after it '
          'dropped it', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);
        await sendAddresses([home]);

        await sendAddresses([home, work]);

        expect(idsOf(bloc.state), ['home', 'work']);
      });

      test('should show the address when the list that dropped it before the '
          'answer has it again after', () async {
        await startWith([home, work]);
        await delete('work');
        await sendAddresses([home]);
        await answer(deletes.single, ok);

        await sendAddresses([home, work]);

        expect(idsOf(bloc.state), ['home', 'work']);
      });

      for (final (failure, isOffline) in const [
        (NetworkFailure(), true),
        (ServerFailure(), false),
      ]) {
        test('should put the address back in its place with a notice when the '
            'delete fails with $failure', () async {
          await startWith(all);
          await delete('work', wasCurrent: true);
          states.clear();

          await answer(deletes.single, ApiFailure(failure));

          expect(states, [
            shown(
              [for (final address in all) (address, const AreaPending())],
              notice: AddressDeleteFailedNotice(
                1,
                id: 'work',
                wasCurrent: true,
                isOffline: isOffline,
              ),
            ),
          ]);
        });
      }

      test('should delete the address when it is asked again after a '
          'failure', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.first, const ApiFailure(ServerFailure()));

        await delete('work');
        await answer(deletes.last, ok);

        expect(idsOf(bloc.state), ['home']);
        expect(bloc.state.notice, AddressDeletedNotice(2, deletedOf(work)));
      });

      test(
        'should give two notices when the same delete fails twice',
        () async {
          await startWith([home, work]);
          for (var i = 0; i < 2; i++) {
            await delete('work');
            await answer(deletes.last, const ApiFailure(ServerFailure()));
          }

          expect(notices(), const [
            AddressDeleteFailedNotice(
              1,
              id: 'work',
              wasCurrent: false,
              isOffline: false,
            ),
            AddressDeleteFailedNotice(
              2,
              id: 'work',
              wasCurrent: false,
              isOffline: false,
            ),
          ]);
        },
      );

      test('should give the deleted address when the answer is lost after the '
          "server's list dropped it", () async {
        await startWith([home, work]);
        await delete('work');
        await sendAddresses([home]);

        await answer(deletes.single, const ApiFailure(NetworkFailure()));

        expect(notices(), [AddressDeletedNotice(1, deletedOf(work))]);
      });

      test('should give the deleted address when the answer is lost with the '
          'connection, after the server dropped it', () async {
        await startWith([home, work]);
        await delete('work');
        await sendAddresses([home]);
        await sendAddresses([home], fromServer: false);

        await answer(deletes.single, const ApiFailure(NetworkFailure()));

        expect(notices(), [AddressDeletedNotice(1, deletedOf(work))]);
      });

      test('should fail when only the copy on the phone misses the '
          'address', () async {
        await startWith([home, work]);
        await delete('work');
        await sendAddresses([home], fromServer: false);

        await answer(deletes.single, const ApiFailure(NetworkFailure()));

        expect(notices().single, isA<AddressDeleteFailedNotice>());
      });

      test(
        'should give the deleted address when a failed delete is asked again '
        'after the list dropped the address',
        () async {
          await startWith([home, work]);
          await delete('work');
          await answer(deletes.first, const ApiFailure(NetworkFailure()));
          await sendAddresses([home]);

          await delete('work');
          await answer(deletes.last, ok);

          expect(bloc.state.notice, AddressDeletedNotice(2, deletedOf(work)));
        },
      );

      test('should give the deleted address when a failed delete of a dropped '
          'address fails again', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.first, const ApiFailure(NetworkFailure()));
        await sendAddresses([home]);

        await delete('work');
        await answer(deletes.last, const ApiFailure(NetworkFailure()));

        expect(bloc.state.notice, AddressDeletedNotice(2, deletedOf(work)));
      });

      test('should call the server once when the same address is asked '
          'twice', () async {
        await startWith([home, work]);

        bloc
          ..add(const AddressDeleteRequested(id: 'work', wasCurrent: false))
          ..add(const AddressDeleteRequested(id: 'work', wasCurrent: false));
        await pumpEventQueue();

        verify(() => mockDelete('work')).called(1);
      });

      test('should call nothing when the address is already deleted and the '
          'list still has it', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);

        await delete('work');

        verify(() => mockDelete('work')).called(1);
      });

      test('should do nothing when the address is not in the list', () async {
        await startWith([home]);

        await delete('work');

        expect(states, isEmpty);
        verifyNever(() => mockDelete(any()));
      });

      test('should call the server for both when two addresses are deleted '
          'together', () async {
        await startWith(all);

        await delete('home');
        await delete('work');

        expect(idsOf(bloc.state), ['school']);
        verify(() => mockDelete('home')).called(1);
        verify(() => mockDelete('work')).called(1);
      });

      test('should give a notice for each when two deletes end in another '
          'order', () async {
        await startWith(all);
        await delete('home');
        await delete('work');

        await answer(deletes.last, ok);
        await answer(deletes.first, ok);

        expect(notices(), [
          AddressDeletedNotice(1, deletedOf(work)),
          AddressDeletedNotice(2, deletedOf(home)),
        ]);
      });

      test('should put back only the failed one when two addresses are deleted '
          'together', () async {
        await startWith(all);
        await delete('home');
        await delete('work');

        await answer(deletes.first, const ApiFailure(ServerFailure()));
        await answer(deletes.last, ok);

        expect(idsOf(bloc.state), ['home', 'school']);
      });

      test('should be empty at once when the last address is '
          'deleted', () async {
        await startWith([home]);

        await delete('home');

        expect(states, const [empty]);
      });

      test(
        'should show the last address again when its delete fails',
        () async {
          await startWith([home]);
          await delete('home');

          await answer(deletes.single, const ApiFailure(ServerFailure()));

          expect(bloc.state.status, ViewStatus.success);
          expect(idsOf(bloc.state), ['home']);
        },
      );

      test('should drop the notice when a new list comes after it', () async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);

        await sendAddresses([home]);

        expect(bloc.state, shown([(home, const AreaPending())]));
      });

      test('should follow the areas when a delete is running', () async {
        await startWith([home, work]);
        await delete('work');

        await sendAreas([area1]);

        expect(bloc.state, shown([(home, AreaFound(area1))]));
      });

      test('should stay hidden when the lists start again while the delete is '
          'running', () async {
        await startWith([home, work]);
        await delete('work');

        await send(const AddressesRetried());
        await sendAddresses([home, work]);

        expect(idsOf(bloc.state), ['home']);
      });

      test('should stay loading with the notice when the answer comes before '
          'the list of a retry', () async {
        await startWith([home, work]);
        await delete('work');
        await send(const AddressesRetried());

        await answer(deletes.single, ok);

        expect(
          bloc.state,
          AddressesState(
            uid: uid,
            status: ViewStatus.loading,
            notice: AddressDeletedNotice(1, deletedOf(work)),
          ),
        );
      });

      for (final result in const [ok, ApiFailure<void>(ServerFailure())]) {
        test('should give no notice when the account changed before '
            '$result', () async {
          await startWith([home, work]);
          await delete('work');
          await signIn(otherUid);
          states.clear();

          await answer(deletes.single, result);

          expect(states, isEmpty);
        });
      }

      test('should give no notice when the account left and came back before '
          'the answer', () async {
        await startWith([home, work]);
        await delete('work');
        await signIn(otherUid);
        await signIn();
        states.clear();

        await answer(deletes.single, ok);

        expect(states, isEmpty);
      });

      test('should show what the list has when the account left and came '
          'back', () async {
        await startWith([home, work]);
        await delete('work');
        await signIn(otherUid);
        await signIn();

        await sendAddresses([home, work]);

        expect(idsOf(bloc.state), ['home', 'work']);
      });
    });

    group('AddressRestoreRequested', () {
      /// The work address deleted, with its notice. The live list is behind:
      /// it still has the address.
      Future<void> startDeleted() async {
        await startWith([home, work]);
        await delete('work');
        await answer(deletes.single, ok);
        states.clear();
      }

      for (final label in const [
        HomeLabel(),
        WorkLabel(),
        OtherLabel('بيت العائلة'),
      ]) {
        for (final location in const [
          null,
          GeoLocation(lat: 30.5, lng: 31.25),
        ]) {
          test('should save the same address with its old date when it is '
              '$label at $location', () async {
            await signIn();
            final createdAt = DateTime.utc(2026, 11, 3, 14, 5, 6, 789);

            await restore(
              deletedOf(
                Address(
                  id: 'old',
                  label: label,
                  areaId: 'area2',
                  description: 'الدور الثاني بجوار الصيدلية',
                  location: location,
                  createdAt: createdAt,
                ),
              ),
            );

            verify(
              () => mockSave((
                draft: AddressDraft(
                  id: 'old',
                  label: label,
                  areaId: 'area2',
                  description: 'الدور الثاني بجوار الصيدلية',
                  location: location,
                ),
                restoreCreatedAt: createdAt,
              )),
            ).called(1);
          });
        }
      }

      test('should emit nothing when the server did not answer yet', () async {
        await startDeleted();

        await restore(deletedOf(work));

        expect(states, isEmpty);
      });

      test('should give the restored address when the server saves '
          'it', () async {
        await startDeleted();
        await sendAddresses([home]);
        states.clear();
        final deleted = deletedOf(work, wasCurrent: true);

        await restore(deleted);
        await answer(saves.single, ok);

        expect(states, [
          shown([
            (home, const AreaPending()),
          ], notice: AddressRestoredNotice(2, deleted)),
        ]);
      });

      test('should show the address in its place when the live list has it '
          'again', () async {
        final school = _address('school');
        await startWith([home, work, school]);
        await delete('work');
        await answer(deletes.single, ok);
        await sendAddresses([home, school]);
        await restore(deletedOf(work));
        await answer(saves.single, ok);

        await sendAddresses([home, work, school]);

        expect(idsOf(bloc.state), ['home', 'work', 'school']);
      });

      test('should show the address when it is restored before the live list '
          'dropped it', () async {
        await startDeleted();

        await restore(deletedOf(work));
        await answer(saves.single, ok);

        expect(idsOf(bloc.state), ['home', 'work']);
      });

      for (final (failure, reason) in const [
        (NetworkFailure(), RestoreFailure.offline),
        (ValidationFailure({'addresses': 'limit'}), RestoreFailure.limit),
        (ValidationFailure({'name': 'taken'}), RestoreFailure.nameTaken),
        (ValidationFailure({'area': 'missing'}), RestoreFailure.other),
        (ServerFailure(), RestoreFailure.other),
      ]) {
        test('should give the reason $reason when the restore fails with '
            '$failure', () async {
          await startDeleted();
          final deleted = deletedOf(work, wasCurrent: true);

          await restore(deleted);
          await answer(saves.single, ApiFailure(failure));

          expect(notices(), [
            AddressRestoreFailedNotice(2, deleted, reason: reason),
          ]);
        });
      }

      test('should stay hidden when the restore fails and the live list is '
          'behind', () async {
        await startDeleted();

        await restore(deletedOf(work));
        await answer(saves.single, const ApiFailure(ServerFailure()));

        expect(idsOf(bloc.state), ['home']);
      });

      test('should give two notices when the same restore fails '
          'twice', () async {
        await startDeleted();
        final deleted = deletedOf(work);
        for (var i = 0; i < 2; i++) {
          await restore(deleted);
          await answer(saves.last, const ApiFailure(NetworkFailure()));
        }

        expect(notices(), [
          AddressRestoreFailedNotice(
            2,
            deleted,
            reason: RestoreFailure.offline,
          ),
          AddressRestoreFailedNotice(
            3,
            deleted,
            reason: RestoreFailure.offline,
          ),
        ]);
      });

      test('should stay hidden when the address is deleted again before the '
          'answer of the restore', () async {
        await startDeleted();
        await sendAddresses([home]);
        await restore(deletedOf(work));
        await sendAddresses([home, work]);
        await delete('work');

        await answer(saves.single, ok);

        expect(idsOf(bloc.state), ['home']);
      });

      test('should send nothing when another account is signed in', () async {
        await startDeleted();
        await signIn(otherUid);

        await restore(deletedOf(work));

        verifyNever(() => mockSave(any()));
      });

      test('should send nothing when there is no account', () async {
        await startDeleted();
        await send(const AddressesUserChanged(null));

        await restore(deletedOf(work));

        verifyNever(() => mockSave(any()));
      });

      for (final result in const [ok, ApiFailure<void>(ServerFailure())]) {
        test('should give no notice when the account changed before '
            '$result', () async {
          await startDeleted();
          await restore(deletedOf(work));
          await signIn(otherUid);
          states.clear();

          await answer(saves.single, result);

          expect(states, isEmpty);
        });
      }

      test('should give no notice when the account left and came back before '
          'the answer', () async {
        await startDeleted();
        await restore(deletedOf(work));
        await signIn(otherUid);
        await signIn();
        states.clear();

        await answer(saves.single, ok);

        expect(states, isEmpty);
      });
    });

    group('close', () {
      test('should emit nothing when it closes while a delete is '
          'running', () async {
        await startWith([home, work]);
        await delete('work');
        states.clear();

        await bloc.close();
        await answer(deletes.single, ok);

        expect(states, isEmpty);
      });

      test('should cancel both lists when it closes', () async {
        await startShown();

        await bloc.close();

        expect(addresses.single.hasListener, isFalse);
        expect(areas.single.hasListener, isFalse);
      });

      test('should listen to nothing when it closes right after the account '
          'signs in', () async {
        bloc.add(const AddressesUserChanged(uid));

        await bloc.close();

        verifyNever(() => mockWatchAddresses(any()));
        verifyNever(() => mockWatchAreas());
      });
    });
  });
}
