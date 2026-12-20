import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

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
  late _MockWatchAddresses mockWatchAddresses;
  late _MockWatchDeliveryAreas mockWatchAreas;
  late _MockStartAreasSync mockStartSync;

  // One for each time the bloc listens, in order. They are sync, so a list
  // sent right after an event waits behind it in the queue of the bloc.
  late List<_AddressesController> addresses;
  late List<_AreasController> areas;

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
    bloc = AddressesBloc(mockWatchAddresses, mockWatchAreas, mockStartSync);
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  /// The state with [list], each address with its area.
  AddressesState shown(List<(Address, PlaceArea)> list, {String of = uid}) =>
      AddressesState(
        uid: of,
        status: ViewStatus.success,
        addresses: [
          for (final (address, area) in list)
            SavedAddress(address: address, area: area),
        ],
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

    group('close', () {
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
