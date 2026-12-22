import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:hika_app/features/address/domain/usecases/new_address_id.dart';
import 'package:hika_app/features/address/domain/usecases/open_location_settings.dart';
import 'package:hika_app/features/address/domain/usecases/read_location.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/domain/utils/address_rules.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockNewAddressId extends Mock implements NewAddressId {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockReadLocation extends Mock implements ReadLocation {}

class _MockOpenLocationSettings extends Mock implements OpenLocationSettings {}

class _MockSaveAddress extends Mock implements SaveAddress {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

DeliveryArea _area(
  String id, {
  int fee = 25,
  bool isOpen = true,
  double lat = 30,
}) => DeliveryArea(
  id: id,
  name: 'منطقة $id',
  group: AreaGroup.city,
  fee: FixedFee(amount: fee, minutes: 45),
  isOpen: isOpen,
  center: GeoLocation(lat: lat, lng: 31),
  limitKm: 1,
);

Address _address(String id, AddressLabel label, {GeoLocation? location}) =>
    Address(
      id: id,
      label: label,
      areaId: 'area1',
      description: 'بجوار مسجد النور',
      location: location,
      createdAt: DateTime.utc(2026, 12),
    );

void main() {
  late _MockNewAddressId mockNewId;
  late _MockWatchDeliveryAreas mockWatchAreas;
  late _MockWatchAddresses mockWatchAddresses;
  late _MockReadLocation mockReadLocation;
  late _MockOpenLocationSettings mockOpenSettings;
  late _MockSaveAddress mockSave;
  late _MockStartAreasSync mockStartAreas;
  late StreamController<ApiResult<List<DeliveryArea>>> areas;
  late StreamController<ApiResult<AddressList>> addresses;
  late AddressFormBloc bloc;
  late List<AddressFormState> states;

  const uid = 'u1';
  const newId = 'new1';
  const home = AddressLabelChoice.home;
  const work = AddressLabelChoice.work;
  const other = AddressLabelChoice.other;
  const allErrors = (
    area: AreaError.notChosen,
    description: DescriptionError.short,
    name: NameError.taken,
  );
  final savedHome = _address('home1', const HomeLabel());
  final savedWork = _address('work1', const WorkLabel());
  final savedOther = _address('other1', const OtherLabel('بيت العائلة'));

  // The areas are about 11 km apart, with a limit of 1 km.
  final area1 = _area('area1');
  final area2 = _area('area2', lat: 30.1);
  const nearArea1 = GeoLocation(lat: 30.001, lng: 31);
  const nearArea2 = GeoLocation(lat: 30.101, lng: 31);
  const farFromAll = GeoLocation(lat: 31, lng: 31);

  setUpAll(() {
    registerFallbackValue((ask: true));
    registerFallbackValue(LocationSettingsPage.app);
    registerFallbackValue((
      draft: const AddressDraft(
        id: '',
        label: HomeLabel(),
        areaId: '',
        description: '',
        location: null,
      ),
      restoreCreatedAt: null,
    ));
  });

  setUp(() {
    mockNewId = _MockNewAddressId();
    mockWatchAreas = _MockWatchDeliveryAreas();
    mockWatchAddresses = _MockWatchAddresses();
    areas = StreamController();
    addresses = StreamController();
    when(() => mockNewId(uid)).thenReturn(newId);
    when(() => mockWatchAreas()).thenAnswer((_) => areas.stream);
    when(() => mockWatchAddresses(uid)).thenAnswer((_) => addresses.stream);
    mockReadLocation = _MockReadLocation();
    mockOpenSettings = _MockOpenLocationSettings();
    mockSave = _MockSaveAddress();
    mockStartAreas = _MockStartAreasSync();
    bloc = AddressFormBloc(
      mockNewId,
      mockWatchAreas,
      mockWatchAddresses,
      mockReadLocation,
      mockOpenSettings,
      mockSave,
      mockStartAreas,
    );
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  Future<void> send(AddressFormEvent event) {
    bloc.add(event);
    return pumpEventQueue();
  }

  Future<void> start([Address? address]) =>
      send(AddressFormStarted(uid: uid, address: address));

  /// A new address that starts on [areaId], as from checkout.
  Future<void> startOn(String areaId) =>
      send(AddressFormStarted(uid: uid, areaId: areaId));

  Future<void> receiveAreas(List<DeliveryArea> list) {
    areas.add(ApiSuccess(list));
    return pumpEventQueue();
  }

  Future<void> receiveAddresses(List<Address> list) {
    addresses.add(ApiSuccess(AddressList(addresses: list, isFromServer: true)));
    return pumpEventQueue();
  }

  void phoneAnswers(LocationReading reading) =>
      when(() => mockReadLocation(any()))
          .thenAnswer((_) async => ApiSuccess(reading));

  void phoneFails() =>
      when(() => mockReadLocation(any()))
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

  /// Every read waits for its own completer.
  List<Completer<ApiResult<LocationReading>>> phoneWaits() {
    final reads = <Completer<ApiResult<LocationReading>>>[];
    when(() => mockReadLocation(any())).thenAnswer((_) {
      reads.add(Completer());
      return reads.last.future;
    });
    return reads;
  }

  Future<void> locate(LocationReading reading) {
    phoneAnswers(reading);
    return send(const AddressLocateTapped());
  }

  /// The save that finds them is not part of the fields.
  void showAllErrors() => bloc.emit(bloc.state.copyWith(errors: allErrors));

  group('AddressFormBloc', () {
    test('should be empty when created', () {
      expect(bloc.state, const AddressFormState());
    });

    group('AddressFormStarted', () {
      test('should be empty with a new id when the address is new', () async {
        await start();

        expect(states, const [AddressFormState(addressId: newId)]);
      });

      test('should not be dirty when the address is new', () async {
        await start();

        expect(bloc.state.isDirty, isFalse);
      });

      for (final (address, choice, otherName) in [
        (savedHome, home, ''),
        (savedWork, work, ''),
        (savedOther, other, 'بيت العائلة'),
      ]) {
        test('should be filled and not dirty when it edits a ${choice.name} '
            'address', () async {
          await start(address);

          expect(states, [
            AddressFormState(
              addressId: address.id,
              isEdit: true,
              opened: (
                location: null,
                areaId: 'area1',
                description: 'بجوار مسجد النور',
                label: address.label,
              ),
              areaId: 'area1',
              description: 'بجوار مسجد النور',
              labelChoice: choice,
              otherName: otherName,
            ),
          ]);
          expect(bloc.state.label, address.label);
          expect(bloc.state.isDirty, isFalse);
        });
      }

      test('should not ask for a new id when it edits an address', () async {
        await start(savedHome);

        verifyNever(() => mockNewId(any()));
      });

      test('should have the area, not filled and not dirty, when a new address '
          'starts on one', () async {
        await startOn('area1');

        expect(states, const [
          AddressFormState(
            addressId: newId,
            opened: (
              location: null,
              areaId: 'area1',
              description: '',
              label: null,
            ),
            areaId: 'area1',
          ),
        ]);
        expect(bloc.state.isAreaFilled, isFalse);
        expect(bloc.state.isDirty, isFalse);
      });

      test('should give the closed area when a new address starts on one that '
          'is closed', () async {
        await startOn('area1');

        await receiveAreas([_area('area1', isOpen: false), area2]);

        expect(bloc.state.area, _area('area1', isOpen: false));
      });

      test('should have no area and not be dirty when a new address starts on '
          'one that was removed', () async {
        await startOn('area1');

        await receiveAreas([area2]);

        expect(bloc.state.area, isNull);
        expect(bloc.state.isDirty, isFalse);
      });

      test('should keep the area of the address when it edits one with another '
          'area', () async {
        await send(
          AddressFormStarted(uid: uid, address: savedHome, areaId: 'area2'),
        );

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.isDirty, isFalse);
      });

      test('should keep the id and the fields when started again', () async {
        await start();
        await send(const AddressDescriptionChanged('بجوار البنك'));
        states.clear();

        await start();

        expect(states, isEmpty);
        verify(() => mockNewId(uid)).called(1);
      });
    });

    group('areas', () {
      test('should have no area when the areas are not here yet', () async {
        await start(savedHome);

        expect(bloc.state.areas, isNull);
        expect(bloc.state.area, isNull);
      });

      test('should give the chosen area when the areas arrive', () async {
        await start(savedHome);

        await receiveAreas([_area('area2'), _area('area1')]);

        expect(bloc.state.area, _area('area1'));
      });

      test('should give the new fee when the area changes live', () async {
        await start(savedHome);
        await receiveAreas([_area('area1')]);

        await receiveAreas([_area('area1', fee: 40)]);

        expect(bloc.state.area, _area('area1', fee: 40));
      });

      test('should keep the area when it closes in an edit', () async {
        await start(savedHome);
        await receiveAreas([_area('area1')]);

        await receiveAreas([_area('area1', isOpen: false)]);

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.area, _area('area1', isOpen: false));
      });

      test('should have no area when the chosen one is removed', () async {
        await start(savedHome);
        await receiveAreas([_area('area1'), _area('area2')]);

        await receiveAreas([_area('area2')]);

        expect(bloc.state.area, isNull);
      });

      test('should not be dirty when only the lists changed', () async {
        await start(savedHome);

        await receiveAreas([_area('area2')]);
        await receiveAddresses([savedHome, savedWork]);

        expect(bloc.state.isDirty, isFalse);
      });

      test('should still take the fields and the addresses when the areas '
          'fail', () async {
        await start();

        areas.add(const ApiFailure(NetworkFailure()));
        await send(const AddressAreaPicked('area1'));
        await receiveAddresses([savedHome]);

        expect(bloc.state.areas, isNull);
        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.addresses, [savedHome]);
      });

      test('should keep the areas when a failure comes after them', () async {
        await start(savedHome);
        await receiveAreas([_area('area1')]);
        states.clear();

        areas.add(const ApiFailure(ServerFailure()));
        await pumpEventQueue();

        expect(states, isEmpty);
        expect(bloc.state.area, _area('area1'));
      });
    });

    group('addresses', () {
      test('should offer every name when no address is saved', () async {
        await start();

        expect(bloc.state.offeredLabels, [home, work, other]);
      });

      test('should not offer home when another address has it', () async {
        await start();

        await receiveAddresses([savedHome]);

        expect(bloc.state.offeredLabels, [work, other]);
      });

      test('should not offer work when another address has it', () async {
        await start();

        await receiveAddresses([savedWork]);

        expect(bloc.state.offeredLabels, [home, other]);
      });

      test('should not offer home when another address has it typed', () async {
        await start();

        await receiveAddresses([_address('a1', const OtherLabel('البيت'))]);

        expect(bloc.state.offeredLabels, [work, other]);
      });

      test('should offer home when it edits the home address', () async {
        await start(savedHome);
        await receiveAddresses([savedHome, savedWork]);

        await send(const AddressLabelChosen(other));

        expect(bloc.state.offeredLabels, [home, other]);
      });

      for (final (choice, saved) in [(home, savedHome), (work, savedWork)]) {
        test('should still offer ${choice.name} when it was chosen before a '
            'list that has it', () async {
          await start();
          await send(AddressLabelChosen(choice));

          await receiveAddresses([saved]);

          expect(bloc.state.labelChoice, choice);
          expect(bloc.state.offeredLabels, [home, work, other]);
        });
      }

      test('should choose other, not dirty, when home and work are '
          'saved', () async {
        await start();

        await receiveAddresses([savedHome, savedWork]);

        expect(bloc.state.offeredLabels, [other]);
        expect(bloc.state.labelChoice, other);
        expect(bloc.state.isDirty, isFalse);
      });

      test('should stay dirty when other is chosen by itself after the '
          'customer typed', () async {
        await start();
        await send(const AddressDescriptionChanged('بجوار البنك'));

        await receiveAddresses([savedHome, savedWork]);

        expect(bloc.state.labelChoice, other);
        expect(bloc.state.isDirty, isTrue);
      });

      test('should clear the name error only when other is chosen by '
          'itself', () async {
        await start();
        showAllErrors();

        await receiveAddresses([savedHome, savedWork]);

        expect(bloc.state.errors, (
          area: AreaError.notChosen,
          description: DescriptionError.short,
          name: null,
        ));
      });

      test('should choose nothing when one fixed name is left', () async {
        await start();

        await receiveAddresses([savedHome]);

        expect(bloc.state.labelChoice, isNull);
      });

      test('should still take the fields and the areas when the addresses '
          'fail', () async {
        await start();

        addresses.add(const ApiFailure(ServerFailure()));
        await send(const AddressAreaPicked('area1'));
        await receiveAreas([_area('area1')]);

        expect(bloc.state.area, _area('area1'));
        expect(bloc.state.offeredLabels, [home, work, other]);
      });

      test('should keep the addresses when a failure comes after '
          'them', () async {
        await start();
        await receiveAddresses([savedHome]);
        states.clear();

        addresses.add(const ApiFailure(NetworkFailure()));
        await pumpEventQueue();

        expect(states, isEmpty);
        expect(bloc.state.addresses, [savedHome]);
      });
    });

    group('AddressAreaPicked', () {
      test('should be dirty when the area changes', () async {
        await start(savedHome);

        await send(const AddressAreaPicked('area2'));

        expect(bloc.state.areaId, 'area2');
        expect(bloc.state.isDirty, isTrue);
      });

      test('should not be dirty when the old area is back', () async {
        await start(savedHome);
        await send(const AddressAreaPicked('area2'));

        await send(const AddressAreaPicked('area1'));

        expect(bloc.state.isDirty, isFalse);
      });

      test('should clear the area error only', () async {
        await start();
        showAllErrors();

        await send(const AddressAreaPicked('area1'));

        expect(bloc.state.errors, (
          area: null,
          description: DescriptionError.short,
          name: NameError.taken,
        ));
      });
    });

    group('AddressDescriptionChanged', () {
      test('should be dirty when the description changes', () async {
        await start(savedHome);

        await send(const AddressDescriptionChanged('بجوار البنك'));

        expect(bloc.state.description, 'بجوار البنك');
        expect(bloc.state.isDirty, isTrue);
      });

      test('should not be dirty when the old description is back', () async {
        await start(savedHome);
        await send(const AddressDescriptionChanged('بجوار البنك'));

        await send(const AddressDescriptionChanged('بجوار مسجد النور'));

        expect(bloc.state.isDirty, isFalse);
      });

      test('should clear the description error only', () async {
        await start();
        showAllErrors();

        await send(const AddressDescriptionChanged('ب'));

        expect(bloc.state.errors, (
          area: AreaError.notChosen,
          description: null,
          name: NameError.taken,
        ));
      });
    });

    group('AddressLabelChosen', () {
      test('should be dirty when the name changes', () async {
        await start(savedHome);

        await send(const AddressLabelChosen(work));

        expect(bloc.state.label, const WorkLabel());
        expect(bloc.state.isDirty, isTrue);
      });

      test('should not be dirty when the old name is back', () async {
        await start(savedHome);
        await send(const AddressLabelChosen(work));

        await send(const AddressLabelChosen(home));

        expect(bloc.state.isDirty, isFalse);
      });

      test('should keep the typed name when another name is chosen and '
          'left', () async {
        await start();
        await send(const AddressLabelChosen(other));
        await send(const AddressOtherNameChanged('بيت العائلة'));

        await send(const AddressLabelChosen(home));
        expect(bloc.state.label, const HomeLabel());
        await send(const AddressLabelChosen(other));

        expect(bloc.state.label, const OtherLabel('بيت العائلة'));
      });

      test('should clear the name error only', () async {
        await start();
        showAllErrors();

        await send(const AddressLabelChosen(home));

        expect(bloc.state.errors, (
          area: AreaError.notChosen,
          description: DescriptionError.short,
          name: null,
        ));
      });
    });

    group('AddressOtherNameChanged', () {
      test('should be dirty when the typed name changes', () async {
        await start(savedOther);

        await send(const AddressOtherNameChanged('بيت الجد'));

        expect(bloc.state.label, const OtherLabel('بيت الجد'));
        expect(bloc.state.isDirty, isTrue);
      });

      test('should not be dirty when the old typed name is back', () async {
        await start(savedOther);
        await send(const AddressOtherNameChanged('بيت الجد'));

        await send(const AddressOtherNameChanged('بيت العائلة'));

        expect(bloc.state.isDirty, isFalse);
      });

      test('should clear the name error only', () async {
        await start(savedOther);
        showAllErrors();

        await send(const AddressOtherNameChanged('بيت الجد'));

        expect(bloc.state.errors, (
          area: AreaError.notChosen,
          description: DescriptionError.short,
          name: null,
        ));
      });
    });

    group('AddressLocateTapped', () {
      test('should locate then have the location, with no note, when it is '
          'found', () async {
        await start();
        states.clear();

        await locate(const LocationFound(nearArea1));

        expect(states, const [
          AddressFormState(addressId: newId, isLocating: true),
          AddressFormState(addressId: newId, location: nearArea1),
        ]);
      });

      test('should let the permission alert show', () async {
        await start();

        await locate(const LocationFound(nearArea1));

        verify(() => mockReadLocation((ask: true))).called(1);
      });

      test('should be dirty when a location is found', () async {
        await start();

        await locate(const LocationFound(nearArea1));

        expect(bloc.state.isDirty, isTrue);
      });

      test('should stay dirty when other is chosen by itself after a location '
          'is found', () async {
        await start();
        await locate(const LocationFound(nearArea1));

        await receiveAddresses([savedHome, savedWork]);

        expect(bloc.state.labelChoice, other);
        expect(bloc.state.isDirty, isTrue);
      });

      test('should be idle with no note when it is denied once', () async {
        await start();
        states.clear();

        await locate(const LocationDenied());

        expect(states, const [
          AddressFormState(addressId: newId, isLocating: true),
          AddressFormState(addressId: newId),
        ]);
      });

      for (final (reading, note) in const [
        (LocationDeniedForever(), LocationNote.denied),
        (LocationApproximate(), LocationNote.approximate),
        (LocationServiceOff(), LocationNote.serviceOff),
      ]) {
        test('should show the ${note.name} note when the phone answers '
            '$reading', () async {
          await start();

          await locate(reading);

          expect(bloc.state, AddressFormState(addressId: newId, note: note));
        });
      }

      test('should show the failed note when the read fails', () async {
        await start();
        phoneFails();

        await send(const AddressLocateTapped());

        expect(
          bloc.state,
          const AddressFormState(addressId: newId, note: LocationNote.failed),
        );
      });

      test('should clear the note when it is tried again', () async {
        await start();
        phoneFails();
        await send(const AddressLocateTapped());
        phoneWaits();

        await send(const AddressLocateTapped());

        expect(bloc.state.note, isNull);
        expect(bloc.state.isLocating, isTrue);
      });

      test('should have no note when it is denied once after the denied '
          'note', () async {
        await start();
        await locate(const LocationDeniedForever());

        await locate(const LocationDenied());

        expect(bloc.state.note, isNull);
      });

      test('should keep the old location with the note when an update '
          'fails', () async {
        await start();
        await locate(const LocationFound(nearArea1));
        phoneFails();

        await send(const AddressLocateTapped());

        expect(bloc.state.location, nearArea1);
        expect(bloc.state.note, LocationNote.failed);
      });

      test('should read once when tapped twice', () async {
        await start();
        final reads = phoneWaits();

        bloc.add(const AddressLocateTapped());
        await send(const AddressLocateTapped());
        reads.single.complete(const ApiSuccess(LocationFound(nearArea1)));
        await pumpEventQueue();

        expect(bloc.state.location, nearArea1);
        verify(() => mockReadLocation(any())).called(1);
      });

      test('should keep what the customer changed when the location comes '
          'after it', () async {
        await start();
        final reads = phoneWaits();
        await send(const AddressLocateTapped());

        await send(const AddressDescriptionChanged('بجوار البنك'));
        reads.single.complete(const ApiSuccess(LocationFound(nearArea1)));
        await pumpEventQueue();

        expect(bloc.state.description, 'بجوار البنك');
        expect(bloc.state.location, nearArea1);
      });

      test('should change nothing when it closes while reading', () async {
        await start();
        final reads = phoneWaits();
        await send(const AddressLocateTapped());
        states.clear();

        await bloc.close();
        reads.single.complete(const ApiSuccess(LocationFound(nearArea1)));
        await pumpEventQueue();

        expect(states, isEmpty);
      });
    });

    group('nearest area', () {
      test('should fill the nearest area when none is chosen', () async {
        await start();
        await receiveAreas([area1, area2]);

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.area, area2);
        expect(bloc.state.isAreaFilled, isTrue);
      });

      test('should clear the area error only when it fills the area', () async {
        await start();
        await receiveAreas([area1]);
        showAllErrors();

        await locate(const LocationFound(nearArea1));

        expect(bloc.state.errors, (
          area: null,
          description: DescriptionError.short,
          name: NameError.taken,
        ));
      });

      test('should keep the area error when no area is near', () async {
        await start();
        await receiveAreas([area1]);
        showAllErrors();

        await locate(const LocationFound(farFromAll));

        expect(bloc.state.errors, allErrors);
      });

      test('should fill nothing when the nearest area is closed', () async {
        await start();
        await receiveAreas([_area('area1', isOpen: false), area2]);

        await locate(const LocationFound(nearArea1));

        expect(bloc.state.areaId, isNull);
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should fill nothing when the nearest area is too far', () async {
        await start();
        await receiveAreas([area1, area2]);

        await locate(const LocationFound(farFromAll));

        expect(bloc.state.areaId, isNull);
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should fill the area when the areas come after the '
          'location', () async {
        await start();
        await locate(const LocationFound(nearArea1));
        expect(bloc.state.areaId, isNull);

        await receiveAreas([area1, area2]);

        expect(bloc.state.area, area1);
        expect(bloc.state.isAreaFilled, isTrue);
      });

      test('should fill nothing when the areas come and there is no '
          'location', () async {
        await start();

        await receiveAreas([area1]);

        expect(bloc.state.areaId, isNull);
      });

      test('should keep the chosen area when a location is found near '
          'another', () async {
        await start();
        await receiveAreas([area1, area2]);
        await send(const AddressAreaPicked('area1'));

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should keep the started area when a location is found near '
          'another', () async {
        await startOn('area1');
        await receiveAreas([area1, area2]);

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should keep the started area when the areas come after the '
          'location', () async {
        await startOn('area1');
        await locate(const LocationFound(nearArea2));

        await receiveAreas([area1, area2]);

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should fill the nearest area when the started one was '
          'removed', () async {
        await startOn('area1');
        await receiveAreas([area2]);

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.area, area2);
        expect(bloc.state.isAreaFilled, isTrue);
      });

      test('should keep the area chosen while reading', () async {
        await start();
        await receiveAreas([area1, area2]);
        final reads = phoneWaits();
        await send(const AddressLocateTapped());

        await send(const AddressAreaPicked('area1'));
        reads.single.complete(const ApiSuccess(LocationFound(nearArea2)));
        await pumpEventQueue();

        expect(bloc.state.areaId, 'area1');
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should keep the chosen area when the areas come after it and the '
          'location', () async {
        await start();
        await send(const AddressAreaPicked('area1'));
        await locate(const LocationFound(nearArea2));

        await receiveAreas([area1, area2]);

        expect(bloc.state.areaId, 'area1');
      });

      test('should fill the area when the chosen one was removed', () async {
        await start(savedHome);
        await receiveAreas([area2]);

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.area, area2);
        expect(bloc.state.isAreaFilled, isTrue);
      });

      test('should stay empty and not dirty when an edit with a location opens '
          'on a removed area', () async {
        await start(_address('home1', const HomeLabel(), location: nearArea2));

        await receiveAreas([area2]);

        expect(bloc.state.area, isNull);
        expect(bloc.state.isDirty, isFalse);
      });

      test('should move the filled area when an update is elsewhere', () async {
        await start();
        await receiveAreas([area1, area2]);
        await locate(const LocationFound(nearArea1));

        await locate(const LocationFound(nearArea2));

        expect(bloc.state.area, area2);
        expect(bloc.state.isAreaFilled, isTrue);
      });

      test('should empty the filled area when an update is far from '
          'every area', () async {
        await start();
        await receiveAreas([area1, area2]);
        await locate(const LocationFound(nearArea1));

        await locate(const LocationFound(farFromAll));

        expect(bloc.state.areaId, isNull);
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should keep the area picked by hand over a filled one when an '
          'update is elsewhere', () async {
        await start();
        await receiveAreas([area1, area2]);
        await locate(const LocationFound(nearArea1));

        await send(const AddressAreaPicked('area1'));
        expect(bloc.state.isAreaFilled, isFalse);
        await locate(const LocationFound(nearArea2));

        expect(bloc.state.areaId, 'area1');
      });
    });

    group('isFar', () {
      final editNearArea1 = _address(
        'home1',
        const HomeLabel(),
        location: nearArea1,
      );
      final editFar = _address('home1', const HomeLabel(), location: nearArea2);

      test('should be far when an edit opens with a location past the limit of '
          'its area', () async {
        await start(editFar);

        await receiveAreas([area1, area2]);

        expect(bloc.state.isFar, isTrue);
        expect(bloc.state.isDirty, isFalse);
      });

      test('should not be far when an edit opens with a location in its '
          'area', () async {
        await start(editNearArea1);

        await receiveAreas([area1, area2]);

        expect(bloc.state.isFar, isFalse);
      });

      test('should be far when another area is picked', () async {
        await start(editNearArea1);
        await receiveAreas([area1, area2]);

        await send(const AddressAreaPicked('area2'));

        expect(bloc.state.isFar, isTrue);
      });

      test('should not be far when there is no location', () async {
        await start(savedHome);

        await receiveAreas([area1]);

        expect(bloc.state.isFar, isFalse);
      });

      test('should not be far when the areas are not here yet', () async {
        await start(editFar);

        expect(bloc.state.isFar, isFalse);
      });
    });

    group('AddressLocationRemoved', () {
      test('should have no location and keep the area, without its line, when '
          'the area was filled', () async {
        await start();
        await receiveAreas([area1]);
        await locate(const LocationFound(nearArea1));

        await send(const AddressLocationRemoved());

        expect(bloc.state.location, isNull);
        expect(bloc.state.area, area1);
        expect(bloc.state.isAreaFilled, isFalse);
      });

      test('should be dirty when the saved location is removed', () async {
        await start(_address('home1', const HomeLabel(), location: nearArea1));

        await send(const AddressLocationRemoved());

        expect(bloc.state.isDirty, isTrue);
      });

      test('should not bring a location back when removed while '
          'reading', () async {
        await start();
        await locate(const LocationFound(nearArea1));
        final reads = phoneWaits();
        await send(const AddressLocateTapped());

        await send(const AddressLocationRemoved());
        expect(bloc.state.isLocating, isFalse);
        reads.single.complete(const ApiSuccess(LocationFound(nearArea2)));
        await pumpEventQueue();

        expect(bloc.state, const AddressFormState(addressId: newId));
      });

      test('should not bring a location back when the answer comes right after '
          'the tap', () async {
        await start();
        await locate(const LocationFound(nearArea1));
        final reads = phoneWaits();
        await send(const AddressLocateTapped());

        bloc.add(const AddressLocationRemoved());
        reads.single.complete(const ApiSuccess(LocationFound(nearArea2)));
        await pumpEventQueue();

        expect(bloc.state.location, isNull);
      });

      test('should read again when tapped after a removal while '
          'reading', () async {
        await start();
        await locate(const LocationFound(nearArea1));
        final reads = phoneWaits();
        await send(const AddressLocateTapped());
        await send(const AddressLocationRemoved());

        await send(const AddressLocateTapped());
        reads.last.complete(const ApiSuccess(LocationFound(nearArea2)));
        await pumpEventQueue();

        expect(reads, hasLength(2));
        expect(bloc.state.location, nearArea2);
      });
    });

    group('AddressResumed', () {
      for (final reading in const [
        LocationDeniedForever(),
        LocationApproximate(),
        LocationServiceOff(),
      ]) {
        test('should locate then have the location when it is allowed after '
            '$reading', () async {
          await start();
          await locate(reading);
          clearInteractions(mockReadLocation);
          phoneAnswers(const LocationFound(nearArea1));
          states.clear();

          await send(const AddressResumed());

          expect(states, const [
            AddressFormState(addressId: newId, isLocating: true),
            AddressFormState(addressId: newId, location: nearArea1),
          ]);
          verify(() => mockReadLocation((ask: false))).called(1);
          verifyNoMoreInteractions(mockReadLocation);
        });
      }

      test('should keep the denied note when it is still denied', () async {
        await start();
        await locate(const LocationDeniedForever());
        phoneAnswers(const LocationDenied());

        await send(const AddressResumed());

        expect(
          bloc.state,
          const AddressFormState(addressId: newId, note: LocationNote.denied),
        );
      });

      test('should have no note when the service is on now but it can still '
          'ask', () async {
        await start();
        await locate(const LocationServiceOff());
        phoneAnswers(const LocationDenied());

        await send(const AddressResumed());

        expect(bloc.state, const AddressFormState(addressId: newId));
      });

      test('should not read when there is no note', () async {
        await start();
        states.clear();

        await send(const AddressResumed());

        expect(states, isEmpty);
        verifyNever(() => mockReadLocation(any()));
      });

      test('should not read when the last read failed', () async {
        await start();
        phoneFails();
        await send(const AddressLocateTapped());
        clearInteractions(mockReadLocation);

        await send(const AddressResumed());

        expect(bloc.state.note, LocationNote.failed);
        verifyNever(() => mockReadLocation(any()));
      });

      test('should not read again when a tap is reading, also after it '
          'ends', () async {
        await start();
        await locate(const LocationDeniedForever());
        clearInteractions(mockReadLocation);
        final reads = phoneWaits();
        await send(const AddressLocateTapped());

        await send(const AddressResumed());
        reads.single.complete(const ApiSuccess(LocationDeniedForever()));
        await pumpEventQueue();

        expect(bloc.state.note, LocationNote.denied);
        verify(() => mockReadLocation(any())).called(1);
      });

      test('should read once when tapped while a resume is reading', () async {
        await start();
        await locate(const LocationServiceOff());
        clearInteractions(mockReadLocation);
        final reads = phoneWaits();
        await send(const AddressResumed());

        await send(const AddressLocateTapped());
        reads.first.complete(const ApiSuccess(LocationFound(nearArea1)));
        await pumpEventQueue();

        expect(bloc.state.location, nearArea1);
        verify(() => mockReadLocation(any())).called(1);
      });
    });

    group('AddressSettingsTapped', () {
      for (final (reading, page) in const [
        (LocationDeniedForever(), LocationSettingsPage.app),
        (LocationApproximate(), LocationSettingsPage.app),
        (LocationServiceOff(), LocationSettingsPage.service),
      ]) {
        test('should open the ${page.name} page and change nothing when the '
            'phone answered $reading', () async {
          when(() => mockOpenSettings(any()))
              .thenAnswer((_) async => const ApiSuccess(null));
          await start();
          await locate(reading);
          states.clear();

          await send(const AddressSettingsTapped());

          verify(() => mockOpenSettings(page)).called(1);
          verifyNoMoreInteractions(mockOpenSettings);
          expect(states, isEmpty);
        });
      }

      test('should open nothing when the note is not about the '
          'settings', () async {
        await start();
        phoneFails();
        await send(const AddressLocateTapped());

        await send(const AddressSettingsTapped());

        verifyNever(() => mockOpenSettings(any()));
      });

      test('should open the page once when tapped twice', () async {
        final opened = Completer<ApiResult<void>>();
        when(() => mockOpenSettings(any())).thenAnswer((_) => opened.future);
        await start();
        await locate(const LocationServiceOff());

        bloc.add(const AddressSettingsTapped());
        await send(const AddressSettingsTapped());
        opened.complete(const ApiSuccess(null));
        await pumpEventQueue();

        verify(() => mockOpenSettings(any())).called(1);
      });

      test('should give a new outcome each time the page does not '
          'open', () async {
        when(() => mockOpenSettings(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await start();
        await locate(const LocationDeniedForever());

        await send(const AddressSettingsTapped());
        expect(bloc.state.outcome, (
          kind: AddressFormOutcome.settingsFailed,
          seq: 1,
        ));
        await send(const AddressSettingsTapped());

        expect(bloc.state.outcome, (
          kind: AddressFormOutcome.settingsFailed,
          seq: 2,
        ));
        expect(bloc.state.note, LocationNote.denied);
      });
    });

    group('AddressSaveTapped', () {
      const description = 'بجوار مسجد النور';
      const noErrors = (area: null, description: null, name: null);

      void serverAnswers(ApiResult<void> result) =>
          when(() => mockSave(any())).thenAnswer((_) async => result);

      /// Every save waits for its own completer.
      List<Completer<ApiResult<void>>> serverWaits() {
        final saves = <Completer<ApiResult<void>>>[];
        when(() => mockSave(any())).thenAnswer((_) {
          saves.add(Completer());
          return saves.last.future;
        });
        return saves;
      }

      Future<void> save() => send(const AddressSaveTapped());

      List<AddressDraft> sentDrafts() =>
          verify(() => mockSave(captureAny())).captured
              .cast<({AddressDraft draft, DateTime? restoreCreatedAt})>()
              .map((params) => params.draft)
              .toList();

      void verifyNothingSent() => verifyNever(() => mockSave(any()));

      /// A new home address with everything but an area.
      Future<void> startWithoutArea() async {
        await start();
        await send(const AddressDescriptionChanged(description));
        await send(const AddressLabelChosen(home));
      }

      /// A new home address that can be saved.
      Future<void> startFilled() async {
        await startWithoutArea();
        await receiveAreas([area1, area2]);
        await send(const AddressAreaPicked('area1'));
      }

      AddressFormOutcome? outcome() => bloc.state.outcome?.kind;

      setUp(() => serverAnswers(const ApiSuccess(null)));

      group('check', () {
        test('should show the three errors and send nothing when the form is '
            'empty', () async {
          await start();
          await receiveAreas([area1]);

          await save();

          expect(bloc.state.errors, (
            area: AreaError.notChosen,
            description: DescriptionError.empty,
            name: NameError.notChosen,
          ));
          expect(bloc.state.outcome, (
            kind: AddressFormOutcome.invalid,
            seq: 1,
          ));
          expect(bloc.state.isSaving, isFalse);
          verifyNothingSent();
        });

        test('should say the description is short when it has under 10 '
            'letters', () async {
          await startFilled();
          await send(const AddressDescriptionChanged('عند البنك'));

          await save();

          expect(bloc.state.errors, (
            area: null,
            description: DescriptionError.short,
            name: null,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
          verifyNothingSent();
        });

        test('should say the name is taken when another address has '
            'it', () async {
          await startFilled();
          await receiveAddresses([savedHome]);

          await save();

          expect(bloc.state.errors, (
            area: null,
            description: null,
            name: NameError.taken,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
          verifyNothingSent();
        });

        test('should say the area is missing when the restaurant removed '
            'it', () async {
          await startFilled();
          await receiveAreas([area2]);

          await save();

          expect(bloc.state.errors.area, AreaError.missing);
          verifyNothingSent();
        });

        test('should say the area is closed when a new address is in a closed '
            'one', () async {
          await startFilled();
          await receiveAreas([_area('area1', isOpen: false)]);

          await save();

          expect(bloc.state.errors.area, AreaError.closed);
          verifyNothingSent();
        });

        test('should say the area is closed when an edit moves to a closed '
            'one', () async {
          await start(savedHome);
          await receiveAddresses([savedHome]);
          await receiveAreas([area1, _area('area2', isOpen: false)]);
          await send(const AddressAreaPicked('area2'));

          await save();

          expect(bloc.state.errors.area, AreaError.closed);
          verifyNothingSent();
        });

        test('should send an edit that stays in a closed area when the '
            'addresses are not here yet', () async {
          await start(savedHome);
          await receiveAreas([_area('area1', isOpen: false)]);

          await save();

          expect(outcome(), AddressFormOutcome.saved);
          expect(sentDrafts(), hasLength(1));
        });

        test('should be able to save when the errors are fixed', () async {
          await start();
          await receiveAreas([area1]);
          await save();

          await send(const AddressAreaPicked('area1'));
          await send(const AddressDescriptionChanged(description));
          await send(const AddressLabelChosen(home));
          await save();

          expect(bloc.state.outcome, (kind: AddressFormOutcome.saved, seq: 2));
        });
      });

      group('draft', () {
        for (final (choice, label) in const [
          (home, HomeLabel()),
          (work, WorkLabel()),
          (other, OtherLabel('بيت الجد')),
        ]) {
          test('should send a new ${choice.name} address with no location when '
              'it was not shared', () async {
            await startFilled();
            await send(const AddressOtherNameChanged('بيت الجد'));
            await send(AddressLabelChosen(choice));

            await save();

            verify(
              () => mockSave((
                draft: AddressDraft(
                  id: newId,
                  label: label,
                  areaId: 'area1',
                  description: description,
                  location: null,
                ),
                restoreCreatedAt: null,
              )),
            ).called(1);
          });
        }

        test('should send the location when it was found', () async {
          await startFilled();
          await locate(const LocationFound(nearArea1));

          await save();

          expect(sentDrafts().single.location, nearArea1);
        });

        test('should send no location when it was removed', () async {
          await startFilled();
          await locate(const LocationFound(nearArea1));
          await send(const AddressLocationRemoved());

          await save();

          expect(sentDrafts().single.location, isNull);
        });

        test('should send the edit with its own id and location when it edits '
            'an address', () async {
          final saved = _address(
            'other1',
            const OtherLabel('بيت العائلة'),
            location: nearArea1,
          );
          await start(saved);
          await receiveAreas([area1, area2]);
          await receiveAddresses([savedHome, saved]);
          await send(const AddressDescriptionChanged('بجوار البنك الاهلي'));
          await send(const AddressAreaPicked('area2'));

          await save();

          expect(sentDrafts(), const [
            AddressDraft(
              id: 'other1',
              label: OtherLabel('بيت العائلة'),
              areaId: 'area2',
              description: 'بجوار البنك الاهلي',
              location: nearArea1,
            ),
          ]);
        });
      });

      group('result', () {
        test('should be saving then saved when the server accepts', () async {
          await startFilled();
          final before = bloc.state;
          states.clear();

          await save();

          expect(states, [
            before.copyWith(isSaving: true),
            before.copyWith(outcome: (kind: AddressFormOutcome.saved, seq: 1)),
          ]);
        });

        for (final (fields, errors) in const [
          (
            {'description': 'invalid'},
            (area: null, description: DescriptionError.short, name: null),
          ),
          (
            {'name': 'invalid'},
            (area: null, description: null, name: NameError.empty),
          ),
          (
            {'description': 'invalid', 'name': 'invalid'},
            (
              area: null,
              description: DescriptionError.short,
              name: NameError.empty,
            ),
          ),
          (
            {'name': 'taken'},
            (area: null, description: null, name: NameError.taken),
          ),
          (
            {'area': 'missing'},
            (area: AreaError.missing, description: null, name: null),
          ),
          (
            {'area': 'closed'},
            (area: AreaError.closed, description: null, name: null),
          ),
        ]) {
          test('should show the error in its field when the server refuses '
              '$fields', () async {
            serverAnswers(ApiFailure(ValidationFailure(fields)));
            await startFilled();

            await save();

            expect(bloc.state.errors, errors);
            expect(outcome(), AddressFormOutcome.invalid);
            expect(bloc.state.isSaving, isFalse);
          });
        }

        for (final (failure, kind) in const [
          (ValidationFailure({'addresses': 'limit'}), AddressFormOutcome.limit),
          (
            ValidationFailure({'profile': 'missing'}),
            AddressFormOutcome.failed,
          ),
          (NetworkFailure(), AddressFormOutcome.offline),
          (ServerFailure(), AddressFormOutcome.failed),
          (PermissionFailure(), AddressFormOutcome.failed),
          (RateLimitFailure(), AddressFormOutcome.failed),
        ]) {
          test('should end ${kind.name} with no field error and keep the form '
              'when the server answers $failure', () async {
            serverAnswers(ApiFailure(failure));
            await startFilled();
            final before = bloc.state;

            await save();

            expect(bloc.state, before.copyWith(outcome: (kind: kind, seq: 1)));
          });
        }

        test('should send the same id when it is tried again', () async {
          serverAnswers(const ApiFailure(NetworkFailure()));
          await startFilled();

          await save();
          await save();
          await save();

          expect(sentDrafts().map((draft) => draft.id), [newId, newId, newId]);
          verify(() => mockNewId(uid)).called(1);
        });

        test('should give two outcomes when it fails the same way '
            'twice', () async {
          serverAnswers(const ApiFailure(NetworkFailure()));
          await startFilled();

          await save();
          final first = bloc.state.outcome;
          await save();

          expect(first, (kind: AddressFormOutcome.offline, seq: 1));
          expect(bloc.state.outcome, (
            kind: AddressFormOutcome.offline,
            seq: 2,
          ));
        });

        test('should clear the error of the server when it is tried '
            'again', () async {
          serverAnswers(
            const ApiFailure(ValidationFailure({'area': 'closed'})),
          );
          await startFilled();
          await save();
          serverWaits();

          await save();

          expect(bloc.state.errors, noErrors);
          expect(bloc.state.isSaving, isTrue);
        });

        test('should send once when tapped twice', () async {
          final saves = serverWaits();
          await startFilled();

          bloc.add(const AddressSaveTapped());
          await save();
          saves.first.complete(const ApiSuccess(null));
          await pumpEventQueue();

          expect(bloc.state.outcome, (kind: AddressFormOutcome.saved, seq: 1));
          expect(saves, hasLength(1));
        });

        test('should change nothing when it closes while saving', () async {
          final saves = serverWaits();
          await startFilled();
          await save();
          states.clear();

          await bloc.close();
          saves.single.complete(const ApiSuccess(null));
          await pumpEventQueue();

          expect(states, isEmpty);
        });
      });

      group('while saving', () {
        for (final event in const [
          AddressAreaPicked('area2'),
          AddressDescriptionChanged('بجوار البنك الاهلي'),
          AddressLabelChosen(work),
          AddressOtherNameChanged('بيت الجد'),
          AddressLocationRemoved(),
          AddressLocateTapped(),
          AddressResumed(),
          AddressSettingsTapped(),
        ]) {
          test('should ignore ${event.runtimeType} when it is '
              'saving', () async {
            serverWaits();
            when(() => mockOpenSettings(any()))
                .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
            await startFilled();
            // A location and a note, so every event has something to change.
            await locate(const LocationFound(nearArea1));
            await locate(const LocationServiceOff());
            clearInteractions(mockReadLocation);
            await save();
            expect(bloc.state.isSaving, isTrue);
            states.clear();

            await send(event);

            expect(states, isEmpty);
            verifyNever(() => mockReadLocation(any()));
            verifyNever(() => mockOpenSettings(any()));
          });
        }

        test('should ignore a change when it comes right after the '
            'tap', () async {
          await startFilled();

          bloc.add(const AddressSaveTapped());
          bloc.add(const AddressDescriptionChanged('بجوار البنك الاهلي'));
          await pumpEventQueue();

          expect(sentDrafts().single.description, description);
        });

        test('should take a change again when the save failed', () async {
          serverAnswers(const ApiFailure(ServerFailure()));
          await startFilled();
          await save();

          await send(const AddressDescriptionChanged('بجوار البنك الاهلي'));

          expect(bloc.state.description, 'بجوار البنك الاهلي');
        });

        test('should still take the live lists when it is saving', () async {
          serverWaits();
          await startFilled();
          await save();

          await receiveAreas([_area('area1', fee: 40)]);
          await receiveAddresses([savedWork]);

          expect(bloc.state.area, _area('area1', fee: 40));
          expect(bloc.state.addresses, [savedWork]);
          expect(bloc.state.isSaving, isTrue);
        });

        test('should still be saving when the settings opened before it '
            'fail', () async {
          final opened = Completer<ApiResult<void>>();
          when(() => mockOpenSettings(any())).thenAnswer((_) => opened.future);
          serverWaits();
          await startFilled();
          await locate(const LocationServiceOff());
          await send(const AddressSettingsTapped());
          await save();

          opened.complete(const ApiFailure(LaunchFailure()));
          await pumpEventQueue();

          expect(outcome(), AddressFormOutcome.settingsFailed);
          expect(bloc.state.isSaving, isTrue);
        });
      });

      group('while locating', () {
        late List<Completer<ApiResult<LocationReading>>> reads;

        Future<void> startReading() {
          reads = phoneWaits();
          return send(const AddressLocateTapped());
        }

        Future<void> answer(ApiResult<LocationReading> result) {
          reads.single.complete(result);
          return pumpEventQueue();
        }

        test('should be saving and send nothing when the location is not here '
            'yet', () async {
          await startFilled();
          await startReading();

          await save();

          expect(bloc.state.isSaving, isTrue);
          expect(bloc.state.isLocating, isTrue);
          verifyNothingSent();
        });

        test('should save with the location when it is found', () async {
          await startFilled();
          await startReading();
          await save();

          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(sentDrafts().single.location, nearArea1);
          expect(bloc.state.outcome, (kind: AddressFormOutcome.saved, seq: 1));
          expect(bloc.state.isSaving, isFalse);
        });

        test('should save with the area that the location fills when none was '
            'chosen', () async {
          await startWithoutArea();
          await receiveAreas([area1, area2]);
          await startReading();

          await save();
          expect(bloc.state.errors, noErrors);
          await answer(const ApiSuccess(LocationFound(nearArea2)));

          expect(sentDrafts().single.areaId, 'area2');
          expect(outcome(), AddressFormOutcome.saved);
        });

        test('should save with the new area when the filled one closed and the '
            'location is elsewhere', () async {
          await startWithoutArea();
          await receiveAreas([area1, area2]);
          await locate(const LocationFound(nearArea1));
          await receiveAreas([_area('area1', isOpen: false), area2]);
          await startReading();

          await save();
          await answer(const ApiSuccess(LocationFound(nearArea2)));

          expect(sentDrafts().single.areaId, 'area2');
        });

        test('should say no area is chosen when the location is found far from '
            'every area', () async {
          await startWithoutArea();
          await receiveAreas([area1, area2]);
          await startReading();
          await save();

          await answer(const ApiSuccess(LocationFound(farFromAll)));

          expect(bloc.state.errors, (
            area: AreaError.notChosen,
            description: null,
            name: null,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
          expect(bloc.state.isSaving, isFalse);
          verifyNothingSent();
        });

        test('should check the name again when the addresses came while it '
            'waited', () async {
          await startFilled();
          await startReading();
          await save();
          await receiveAddresses([savedHome]);

          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(bloc.state.errors.name, NameError.taken);
          expect(outcome(), AddressFormOutcome.invalid);
          verifyNothingSent();
        });

        test('should show the errors of the description and the name at once, '
            'without the area, when the form is empty', () async {
          await start();
          await receiveAreas([area1]);
          await startReading();

          await save();

          expect(bloc.state.errors, (
            area: null,
            description: DescriptionError.empty,
            name: NameError.notChosen,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
          expect(bloc.state.isSaving, isFalse);
          expect(bloc.state.isLocating, isTrue);
        });

        test(
          'should save nothing when the location comes after the errors were '
          'shown',
          () async {
            await startFilled();
            await send(const AddressDescriptionChanged('عند البنك'));
            await startReading();
            await save();

            await answer(const ApiSuccess(LocationFound(nearArea1)));

            expect(bloc.state.location, nearArea1);
            expect(bloc.state.outcome?.seq, 1);
            verifyNothingSent();
          },
        );

        test('should say at once that the area is closed when the customer '
            'chose it', () async {
          await startFilled();
          await receiveAreas([_area('area1', isOpen: false), area2]);
          await startReading();

          await save();

          expect(bloc.state.errors.area, AreaError.closed);
          expect(outcome(), AddressFormOutcome.invalid);
          expect(bloc.state.isSaving, isFalse);
        });

        for (final (result, note) in const [
          (ApiFailure<LocationReading>(ServerFailure()), LocationNote.failed),
          (
            ApiSuccess<LocationReading>(LocationDeniedForever()),
            LocationNote.denied,
          ),
          (
            ApiSuccess<LocationReading>(LocationApproximate()),
            LocationNote.approximate,
          ),
          (
            ApiSuccess<LocationReading>(LocationServiceOff()),
            LocationNote.serviceOff,
          ),
          (ApiSuccess<LocationReading>(LocationDenied()), null),
        ]) {
          test('should send nothing and end not located with the note '
              '${note?.name} when the location is not found', () async {
            await startFilled();
            await startReading();
            await save();

            await answer(result);

            expect(bloc.state.note, note);
            expect(bloc.state.outcome, (
              kind: AddressFormOutcome.notLocated,
              seq: 1,
            ));
            expect(bloc.state.isSaving, isFalse);
            verifyNothingSent();
          });
        }

        test(
          'should save without a location when tapped again after it was not '
          'found',
          () async {
            await startFilled();
            await startReading();
            await save();
            await answer(const ApiFailure(ServerFailure()));

            await save();

            expect(sentDrafts().single.location, isNull);
            expect(bloc.state.outcome, (
              kind: AddressFormOutcome.saved,
              seq: 2,
            ));
          },
        );

        for (final (name, result) in const [
          ('fails', ApiFailure<LocationReading>(ServerFailure())),
          ('is refused', ApiSuccess<LocationReading>(LocationDenied())),
        ]) {
          test('should send nothing and keep the old location when an update '
              '$name', () async {
            await startFilled();
            await locate(const LocationFound(nearArea1));
            await startReading();
            await save();

            await answer(result);

            expect(outcome(), AddressFormOutcome.notLocated);
            expect(bloc.state.location, nearArea1);
            verifyNothingSent();
          });
        }

        test('should save when an update finds the same location', () async {
          await startFilled();
          await locate(const LocationFound(nearArea1));
          await startReading();
          await save();

          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(sentDrafts().single.location, nearArea1);
        });

        test('should ignore a removal when it waits for the '
            'location', () async {
          await startFilled();
          await startReading();
          await save();

          await send(const AddressLocationRemoved());
          expect(bloc.state.isLocating, isTrue);
          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(sentDrafts().single.location, nearArea1);
        });

        test('should send once when tapped twice', () async {
          await startFilled();
          await startReading();
          await save();

          await save();
          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(sentDrafts(), hasLength(1));
        });

        group('AddressSaveCancelled', () {
          Future<void> cancel() => send(const AddressSaveCancelled());

          test('should end the save only when it waits', () async {
            await startFilled();
            await startReading();
            final before = bloc.state;
            await save();

            await cancel();

            // Not saving, no outcome, the same fields, still reading.
            expect(bloc.state, before);
            verifyNothingSent();
          });

          test(
            'should use the location and send nothing when it is found after '
            'it',
            () async {
              await startWithoutArea();
              await receiveAreas([area1, area2]);
              await startReading();
              await save();
              await cancel();

              await answer(const ApiSuccess(LocationFound(nearArea2)));

              expect(bloc.state.location, nearArea2);
              expect(bloc.state.areaId, 'area2');
              expect(bloc.state.isLocating, isFalse);
              expect(bloc.state.outcome, isNull);
              verifyNothingSent();
            },
          );

          test('should show the note with no outcome when the location is not '
              'found after it', () async {
            await startFilled();
            await startReading();
            await save();
            await cancel();

            await answer(const ApiFailure(ServerFailure()));

            expect(bloc.state.note, LocationNote.failed);
            expect(bloc.state.outcome, isNull);
          });

          test('should wait again and send once when saved after it', () async {
            await startFilled();
            await startReading();
            await save();
            await cancel();

            await save();
            expect(bloc.state.isSaving, isTrue);
            verifyNothingSent();
            await answer(const ApiSuccess(LocationFound(nearArea1)));

            expect(sentDrafts().single.location, nearArea1);
            expect(outcome(), AddressFormOutcome.saved);
          });

          test('should go on with the save when the reading ended just before '
              'it', () async {
            await startFilled();
            await startReading();
            await save();
            final saves = serverWaits();
            // The reading ends, and back comes before the save goes on.
            final ended = bloc.stream.firstWhere((state) => !state.isLocating);
            reads.single.complete(const ApiSuccess(LocationFound(nearArea1)));
            await ended;

            await cancel();

            expect(bloc.state.isSaving, isTrue);
            expect(saves, hasLength(1));
          });

          test('should do nothing when the request is running', () async {
            serverWaits();
            await startFilled();
            await save();
            states.clear();

            await cancel();

            expect(states, isEmpty);
          });
        });

        test('should send nothing when it closes while it waits', () async {
          await startFilled();
          await locate(const LocationFound(nearArea1));
          await startReading();
          await save();
          states.clear();

          await bloc.close();
          await answer(const ApiSuccess(LocationFound(nearArea1)));

          expect(states, isEmpty);
          verifyNothingSent();
        });
      });

      group('without the areas', () {
        Future<void> areasFail(Failure failure) {
          areas.add(ApiFailure(failure));
          return pumpEventQueue();
        }

        for (final (failure, kind) in const [
          (NetworkFailure(), AddressFormOutcome.offline),
          (ServerFailure(), AddressFormOutcome.failed),
        ]) {
          test('should end ${kind.name} with no error and send nothing when '
              'the areas ended with $failure', () async {
            await start(savedHome);
            await areasFail(failure);

            await save();

            expect(bloc.state.outcome, (kind: kind, seq: 1));
            expect(bloc.state.errors, noErrors);
            expect(bloc.state.isSaving, isFalse);
            verifyNothingSent();
          });
        }

        test('should end failed and send nothing when nothing came '
            'yet', () async {
          await start(savedHome);

          await save();

          expect(outcome(), AddressFormOutcome.failed);
          expect(bloc.state.errors, noErrors);
          expect(bloc.state.isSaving, isFalse);
          verifyNothingSent();
        });

        test('should show the errors of the form when no area is '
            'chosen', () async {
          await start();
          await areasFail(const NetworkFailure());

          await save();

          expect(bloc.state.errors, (
            area: AreaError.notChosen,
            description: DescriptionError.empty,
            name: NameError.notChosen,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
        });

        test('should show the other errors only when an area is '
            'chosen', () async {
          await start(savedHome);
          await send(const AddressDescriptionChanged('عند البنك'));

          await save();

          expect(bloc.state.errors, (
            area: null,
            description: DescriptionError.short,
            name: null,
          ));
          expect(outcome(), AddressFormOutcome.invalid);
        });

        test('should start the areas again when a save finds none, so the next '
            'one saves', () async {
          when(() => mockStartAreas())
              .thenAnswer((_) => areas.add(ApiSuccess([area1])));
          await start(savedHome);
          await areasFail(const ServerFailure());
          await save();
          expect(outcome(), AddressFormOutcome.failed);

          await save();

          verify(() => mockStartAreas()).called(1);
          expect(outcome(), AddressFormOutcome.saved);
          expect(sentDrafts(), hasLength(1));
        });

        test('should not start the areas when they are here', () async {
          await startFilled();

          await save();

          verifyNever(() => mockStartAreas());
        });

        test('should save when the areas come while it waits for the '
            'location', () async {
          await start(savedHome);
          final reads = phoneWaits();
          await send(const AddressLocateTapped());
          await save();

          await receiveAreas([area1]);
          reads.single.complete(const ApiSuccess(LocationFound(nearArea1)));
          await pumpEventQueue();

          expect(outcome(), AddressFormOutcome.saved);
          expect(sentDrafts().single.location, nearArea1);
        });
      });
    });
  });
}
