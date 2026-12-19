import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/load_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/save_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoadDeliveryPlace extends Mock implements LoadDeliveryPlace {}

class _MockSaveDeliveryPlace extends Mock implements SaveDeliveryPlace {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

typedef _AreasController = StreamController<ApiResult<List<DeliveryArea>>>;
typedef _AddressesController = StreamController<ApiResult<AddressList>>;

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
  late _MockLoadDeliveryPlace mockLoad;
  late _MockSaveDeliveryPlace mockSave;
  late _MockWatchDeliveryAreas mockWatchAreas;
  late _MockWatchAddresses mockWatchAddresses;

  // One for each time the bloc listens, in order.
  late List<_AreasController> areas;
  late List<_AddressesController> addresses;

  late DeliveryPlaceBloc bloc;
  late List<DeliveryPlaceState> states;

  const uid = 'u1';
  const otherUid = 'u2';
  const areaPlace = AreaPlace('area1');
  const otherAreaPlace = AreaPlace('area2');
  const homePlace = AddressPlace(addressId: 'home', areaId: 'area1');
  const workPlace = AddressPlace(addressId: 'work', areaId: 'area2');
  const empty = DeliveryPlaceState();
  const reading = DeliveryPlaceState(uid: uid);
  const noPlace = DeliveryPlaceState(uid: uid, isReady: true);
  const areaPending = DeliveryPlaceState(
    uid: uid,
    isReady: true,
    place: areaPlace,
    area: AreaPending(),
  );
  const homePending = DeliveryPlaceState(
    uid: uid,
    isReady: true,
    place: homePlace,
    area: AreaPending(),
  );
  const failed = ApiFailure<void>(CacheFailure());

  setUpAll(() {
    registerFallbackValue((uid: '', place: const NoPlace() as DeliveryPlace));
  });

  setUp(() {
    mockLoad = _MockLoadDeliveryPlace();
    mockSave = _MockSaveDeliveryPlace();
    mockWatchAreas = _MockWatchDeliveryAreas();
    mockWatchAddresses = _MockWatchAddresses();
    areas = [];
    addresses = [];
    when(() => mockLoad(any()))
        .thenAnswer((_) async => const ApiSuccess(NoPlace()));
    when(() => mockSave(any())).thenAnswer((_) async => const ApiSuccess(null));
    when(() => mockWatchAreas()).thenAnswer((_) {
      areas.add(_AreasController());
      return areas.last.stream;
    });
    when(() => mockWatchAddresses(any())).thenAnswer((_) {
      addresses.add(_AddressesController());
      return addresses.last.stream;
    });
    bloc = DeliveryPlaceBloc(
      mockLoad,
      mockSave,
      mockWatchAreas,
      mockWatchAddresses,
    );
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  void stubStored(DeliveryPlace place, {String of = uid}) {
    when(() => mockLoad(of)).thenAnswer((_) async => ApiSuccess(place));
  }

  void stubSave(ApiResult<void> result) {
    when(() => mockSave(any())).thenAnswer((_) async => result);
  }

  Future<void> signIn([String id = uid]) {
    bloc.add(DeliveryPlaceUserChanged(id));
    return pumpEventQueue();
  }

  Future<void> choose(DeliveryPlace place) {
    bloc.add(DeliveryPlaceChosen(place));
    return pumpEventQueue();
  }

  Future<void> sendAreas(List<DeliveryArea> list) {
    areas.last.add(ApiSuccess(list));
    return pumpEventQueue();
  }

  ApiResult<AddressList> listOf(List<Address> list, {bool fromServer = true}) =>
      ApiSuccess(AddressList(addresses: list, isFromServer: fromServer));

  Future<void> sendAddresses(List<Address> list, {bool fromServer = true}) {
    addresses.last.add(listOf(list, fromServer: fromServer));
    return pumpEventQueue();
  }

  /// Signed in with [stored] on the phone. The states so far are dropped.
  Future<void> start(DeliveryPlace stored) async {
    stubStored(stored);
    await signIn();
    states.clear();
  }

  void verifySaved(DeliveryPlace place, {String of = uid}) {
    verify(() => mockSave((uid: of, place: place))).called(1);
  }

  void verifyNothingSaved() => verifyNever(() => mockSave(any()));

  group('DeliveryPlaceBloc', () {
    test('should start with no account and not ready when created', () {
      expect(bloc.state, empty);
    });

    group('DeliveryPlaceUserChanged', () {
      test('should be ready with no place when nothing is stored', () async {
        await signIn();

        expect(states, const [reading, noPlace]);
      });

      test('should give the stored area before the areas arrive', () async {
        stubStored(areaPlace);

        await signIn();

        expect(states, const [reading, areaPending]);
      });

      test('should give the area id of a stored address before any list '
          'arrives', () async {
        stubStored(homePlace);

        await signIn();

        expect(states, const [reading, homePending]);
      });

      test('should save nothing when it reads the stored place', () async {
        stubStored(homePlace);

        await signIn();

        verifyNothingSaved();
      });

      test('should be ready with no place when the read fails', () async {
        when(() => mockLoad(uid))
            .thenAnswer((_) async => const ApiFailure(CacheFailure()));

        await signIn();

        expect(states, const [reading, noPlace]);
      });

      test('should not write over the unread place when a list arrives after '
          'a failed read', () async {
        when(() => mockLoad(uid))
            .thenAnswer((_) async => const ApiFailure(CacheFailure()));
        await signIn();

        await sendAddresses([_address('home')]);

        verifyNothingSaved();
      });

      test('should emit nothing when the account is the same', () async {
        await start(areaPlace);

        await signIn();

        expect(states, isEmpty);
        verify(() => mockLoad(uid)).called(1);
      });

      test('should stay empty and listen to nothing for a guest', () async {
        bloc.add(const DeliveryPlaceUserChanged(null));
        await pumpEventQueue();

        expect(states, isEmpty);
        verifyNever(() => mockWatchAreas());
        verifyNever(() => mockWatchAddresses(any()));
      });

      test('should become empty when the account leaves', () async {
        await start(homePlace);

        bloc.add(const DeliveryPlaceUserChanged(null));
        await pumpEventQueue();

        expect(states, const [empty]);
      });

      test('should cancel both lists when the account leaves', () async {
        await start(homePlace);

        bloc.add(const DeliveryPlaceUserChanged(null));
        await pumpEventQueue();

        expect(areas.single.hasListener, isFalse);
        expect(addresses.single.hasListener, isFalse);
      });

      test('should give the place of the other account when it '
          'changes', () async {
        stubStored(otherAreaPlace, of: otherUid);
        await start(homePlace);

        await signIn(otherUid);

        expect(states, const [
          DeliveryPlaceState(uid: otherUid),
          DeliveryPlaceState(
            uid: otherUid,
            isReady: true,
            place: otherAreaPlace,
            area: AreaPending(),
          ),
        ]);
      });

      test('should listen to the addresses of the other account when it '
          'changes', () async {
        await start(homePlace);

        await signIn(otherUid);

        verifyInOrder([
          () => mockWatchAddresses(uid),
          () => mockWatchAddresses(otherUid),
        ]);
        expect(addresses.first.hasListener, isFalse);
        expect(addresses.last.hasListener, isTrue);
      });

      test('should not use the lists of the old account in the other '
          'one', () async {
        stubStored(homePlace, of: otherUid);
        await start(homePlace);
        await sendAreas([_area('area1')]);
        await sendAddresses([_address('home')]);

        await signIn(otherUid);

        expect(bloc.state.address, isNull);
        expect(bloc.state.area, const AreaPending());
      });

      test('should end with the place of the other account when the first '
          'read ends after the change', () async {
        final read = Completer<ApiResult<DeliveryPlace>>();
        when(() => mockLoad(uid)).thenAnswer((_) => read.future);
        stubStored(otherAreaPlace, of: otherUid);
        await signIn();
        await signIn(otherUid);

        read.complete(const ApiSuccess(homePlace));
        await pumpEventQueue();

        expect((bloc.state.uid, bloc.state.place), (otherUid, otherAreaPlace));
        verifyNothingSaved();
      });

      group('with lists of the old session waiting behind a save', () {
        late Completer<ApiResult<void>> save;

        // The bloc is busy with the save, so [next] and then the two lists
        // wait in its queue.
        Future<void> queueListsAfter(List<String?> next) async {
          save = Completer();
          when(() => mockSave(any())).thenAnswer((_) => save.future);
          await start(homePlace);
          await choose(homePlace);
          for (final uid in next) {
            bloc.add(DeliveryPlaceUserChanged(uid));
          }
          areas.first.add(ApiSuccess([_area('area1')]));
          addresses.first.add(listOf(const []));
          await pumpEventQueue();
        }

        test('should ignore them when the account changed', () async {
          stubStored(homePlace, of: otherUid);
          await queueListsAfter([otherUid]);

          save.complete(const ApiSuccess(null));
          await pumpEventQueue();

          expect(
            bloc.state,
            const DeliveryPlaceState(
              uid: otherUid,
              isReady: true,
              place: homePlace,
              area: AreaPending(),
            ),
          );
        });

        test('should ignore them when the same account came back', () async {
          await queueListsAfter([null, uid]);

          save.complete(const ApiSuccess(null));
          await pumpEventQueue();

          expect(bloc.state, homePending);
        });

        test('should stay empty when the account left', () async {
          await queueListsAfter([null]);

          save.complete(const ApiSuccess(null));
          await pumpEventQueue();

          expect(bloc.state, empty);
        });
      });
    });

    group('live areas', () {
      test('should give the live area when the areas arrive', () async {
        await start(areaPlace);

        await sendAreas([_area('area2'), _area('area1')]);

        expect(states, [
          DeliveryPlaceState(
            uid: uid,
            isReady: true,
            place: areaPlace,
            area: AreaFound(_area('area1')),
          ),
        ]);
      });

      test('should give the new area when its fee changes', () async {
        await start(areaPlace);
        await sendAreas([_area('area1')]);

        await sendAreas([_area('area1', fee: 35)]);

        expect(bloc.state.area, AreaFound(_area('area1', fee: 35)));
      });

      test('should keep the place when its area closes', () async {
        await start(areaPlace);

        await sendAreas([_area('area1', isOpen: false)]);

        expect(bloc.state.place, areaPlace);
        expect(bloc.state.area, AreaFound(_area('area1', isOpen: false)));
        verifyNothingSaved();
      });

      test('should keep the place with a missing area when the areas do not '
          'have it', () async {
        await start(areaPlace);

        await sendAreas([_area('area2')]);

        expect(bloc.state.place, areaPlace);
        expect(bloc.state.area, const AreaMissing());
        verifyNothingSaved();
      });

      test('should find the area again when it comes back', () async {
        await start(areaPlace);
        await sendAreas(const []);

        await sendAreas([_area('area1')]);

        expect(bloc.state.area, AreaFound(_area('area1')));
      });

      test('should keep the area pending when the areas fail', () async {
        await start(areaPlace);

        areas.single.add(const ApiFailure(NetworkFailure()));
        await pumpEventQueue();

        expect(bloc.state, areaPending);
      });

      test('should go back to pending when the areas fail after they '
          'arrived', () async {
        await start(areaPlace);
        await sendAreas([_area('area1')]);

        areas.single.add(const ApiFailure(ServerFailure()));
        await pumpEventQueue();

        expect(bloc.state, areaPending);
      });

      test('should emit nothing when the areas arrive with no place', () async {
        await start(const NoPlace());

        await sendAreas([_area('area1')]);

        expect(states, isEmpty);
      });
    });

    group('DeliveryPlaceChosen', () {
      test('should emit the place only after it is saved', () async {
        final save = Completer<ApiResult<void>>();
        when(() => mockSave(any())).thenAnswer((_) => save.future);
        await start(const NoPlace());

        await choose(areaPlace);
        final beforeSave = [...states];
        save.complete(const ApiSuccess(null));
        await pumpEventQueue();

        expect(beforeSave, isEmpty);
        expect(states, const [areaPending]);
        verifySaved(areaPlace);
      });

      test('should give the live area and address at once when the lists are '
          'already here', () async {
        await start(const NoPlace());
        await sendAreas([_area('area1')]);
        await sendAddresses([_address('home')]);

        await choose(homePlace);

        expect(states, [
          DeliveryPlaceState(
            uid: uid,
            isReady: true,
            place: homePlace,
            address: _address('home'),
            area: AreaFound(_area('area1')),
          ),
        ]);
      });

      test('should drop the address when an area is chosen after it', () async {
        await start(homePlace);
        await sendAddresses([_address('home')]);

        await choose(otherAreaPlace);

        expect(bloc.state.place, otherAreaPlace);
        expect(bloc.state.address, isNull);
      });

      test(
        'should apply the place with a notice when the save fails',
        () async {
          stubSave(failed);
          await start(homePlace);

          await choose(areaPlace);

          expect(states, const [
            DeliveryPlaceState(
              uid: uid,
              isReady: true,
              place: areaPlace,
              area: AreaPending(),
              notice: DeliveryPlaceSaveFailedNotice(1),
            ),
          ]);
        },
      );

      test('should give a new notice when the save fails twice', () async {
        stubSave(failed);
        await start(const NoPlace());

        await choose(areaPlace);
        await choose(areaPlace);

        expect(states.map((state) => state.notice), const [
          DeliveryPlaceSaveFailedNotice(1),
          DeliveryPlaceSaveFailedNotice(2),
        ]);
      });

      test('should drop the notice when the next choice is saved', () async {
        stubSave(failed);
        await start(const NoPlace());
        await choose(areaPlace);
        stubSave(const ApiSuccess(null));

        await choose(areaPlace);

        expect(bloc.state, areaPending);
      });

      test('should end with the chosen place when the stored one is still '
          'being read', () async {
        final read = Completer<ApiResult<DeliveryPlace>>();
        when(() => mockLoad(uid)).thenAnswer((_) => read.future);
        await signIn();
        await choose(otherAreaPlace);

        read.complete(const ApiSuccess(homePlace));
        await pumpEventQueue();

        expect(bloc.state.place, otherAreaPlace);
        verifySaved(otherAreaPlace);
      });

      test('should save for the old account only when the save ends after the '
          'account changed', () async {
        final save = Completer<ApiResult<void>>();
        when(() => mockSave(any())).thenAnswer((_) => save.future);
        stubStored(otherAreaPlace, of: otherUid);
        await start(const NoPlace());
        await choose(areaPlace);
        await signIn(otherUid);

        save.complete(const ApiSuccess(null));
        await pumpEventQueue();

        expect((bloc.state.uid, bloc.state.place), (otherUid, otherAreaPlace));
        verifySaved(areaPlace);
        verifyNoMoreInteractions(mockSave);
      });

      test('should do nothing when there is no account', () async {
        await choose(areaPlace);

        expect(states, isEmpty);
        verifyNothingSaved();
      });

      test('should keep the area of an edit when the list is behind', () async {
        await start(homePlace);
        await sendAddresses([_address('home')]);
        const edited = AddressPlace(addressId: 'home', areaId: 'area2');

        await choose(edited);

        expect(bloc.state.place, edited);
      });
    });

    group('live addresses', () {
      test('should give the live address when the addresses arrive', () async {
        await start(homePlace);

        await sendAddresses([_address('work'), _address('home')]);

        expect(states, [
          DeliveryPlaceState(
            uid: uid,
            isReady: true,
            place: homePlace,
            address: _address('home'),
            area: const AreaPending(),
          ),
        ]);
        verifyNothingSaved();
      });

      test('should emit once when the same list comes from the phone and then '
          'from the server', () async {
        await start(homePlace);

        await sendAddresses([_address('home')], fromServer: false);
        await sendAddresses([_address('home')]);

        expect(states, hasLength(1));
      });

      test('should follow and save when the address moves to another '
          'area', () async {
        await start(homePlace);
        await sendAreas([_area('area1'), _area('area2', fee: 40)]);
        states.clear();

        await sendAddresses([_address('home', areaId: 'area2')]);

        const moved = AddressPlace(addressId: 'home', areaId: 'area2');
        expect(states, [
          DeliveryPlaceState(
            uid: uid,
            isReady: true,
            place: moved,
            address: _address('home', areaId: 'area2'),
            area: AreaFound(_area('area2', fee: 40)),
          ),
        ]);
        verifySaved(moved);
      });

      test('should follow with no notice when the new area cannot be '
          'saved', () async {
        stubSave(failed);
        await start(homePlace);

        await sendAddresses([_address('home', areaId: 'area2')]);

        expect(bloc.state.place.areaId, 'area2');
        expect(bloc.state.notice, isNull);
      });

      test('should remove and save when the first list of the server does not '
          'have the stored address', () async {
        await start(homePlace);

        await sendAddresses([_address('work')]);

        expect(states, const [noPlace]);
        verifySaved(const NoPlace());
      });

      test('should remove when a chosen address is deleted', () async {
        await start(const NoPlace());
        await sendAddresses([_address('home'), _address('work')]);
        await choose(homePlace);

        await sendAddresses([_address('work')]);

        expect(bloc.state, noPlace);
        verifySaved(const NoPlace());
      });

      test('should remove with no notice when the removal cannot be '
          'saved', () async {
        stubSave(failed);
        await start(homePlace);

        await sendAddresses(const []);

        expect(states, const [noPlace]);
      });

      test('should keep the place when only the copy on the phone does not '
          'have it', () async {
        await start(homePlace);

        await sendAddresses([_address('work')], fromServer: false);

        expect(bloc.state, homePending);
        verifyNothingSaved();
      });

      test('should keep the place and its address when the addresses '
          'fail', () async {
        await start(homePlace);
        await sendAddresses([_address('home')]);
        states.clear();

        addresses.single.add(const ApiFailure(PermissionFailure()));
        await pumpEventQueue();

        expect(states, isEmpty);
        expect(bloc.state.address, _address('home'));
      });

      test('should leave an area alone when the list is empty', () async {
        await start(areaPlace);

        await sendAddresses(const []);

        expect(bloc.state, areaPending);
        verifyNothingSaved();
      });

      test('should keep an address just saved when the server list does not '
          'have it yet', () async {
        await start(const NoPlace());
        await sendAddresses([_address('home')]);
        await choose(workPlace);

        await sendAddresses([_address('home')]);

        expect(bloc.state.place, workPlace);
      });

      test('should remove an address just saved when a list had it and then '
          'does not', () async {
        await start(const NoPlace());
        await choose(workPlace);
        await sendAddresses(const []);
        await sendAddresses([_address('work', areaId: 'area2')]);

        await sendAddresses(const []);

        expect(bloc.state, noPlace);
      });

      test('should keep a deleted address when it is saved and chosen '
          'again', () async {
        await start(homePlace);
        await sendAddresses([_address('home')]);
        await sendAddresses(const []);
        await choose(homePlace);

        await sendAddresses(const []);
        await sendAddresses([_address('home')]);

        expect(bloc.state.place, homePlace);
        expect(bloc.state.address, _address('home'));
      });

      test('should remove an address chosen again when it is deleted '
          'again', () async {
        await start(homePlace);
        await sendAddresses(const []);
        await choose(homePlace);
        await sendAddresses([_address('home')]);

        await sendAddresses(const []);

        expect(bloc.state, noPlace);
      });

      test('should keep a choice made while a deleted address is being '
          'removed', () async {
        final save = Completer<ApiResult<void>>();
        when(() => mockSave((uid: uid, place: const NoPlace())))
            .thenAnswer((_) => save.future);
        await start(homePlace);
        await sendAddresses(const []);
        await choose(areaPlace);

        save.complete(const ApiSuccess(null));
        await pumpEventQueue();

        expect(states, const [noPlace, areaPending]);
        verifyInOrder([
          () => mockSave((uid: uid, place: const NoPlace())),
          () => mockSave((uid: uid, place: areaPlace)),
        ]);
      });
    });

    group('close', () {
      test('should cancel both lists', () async {
        await start(homePlace);

        await bloc.close();

        expect(areas.single.hasListener, isFalse);
        expect(addresses.single.hasListener, isFalse);
      });

      test('should listen to nothing when the stored place is read after '
          'it', () async {
        final read = Completer<ApiResult<DeliveryPlace>>();
        when(() => mockLoad(uid)).thenAnswer((_) => read.future);
        await signIn();

        final closed = bloc.close();
        read.complete(const ApiSuccess(homePlace));
        await closed;
        await pumpEventQueue();

        verifyNever(() => mockWatchAreas());
        verifyNever(() => mockWatchAddresses(any()));
      });
    });
  });
}
