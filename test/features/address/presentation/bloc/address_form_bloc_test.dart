import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/new_address_id.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/domain/utils/address_rules.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockNewAddressId extends Mock implements NewAddressId {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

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

Address _address(String id, AddressLabel label) => Address(
  id: id,
  label: label,
  areaId: 'area1',
  description: 'بجوار مسجد النور',
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

void main() {
  late _MockNewAddressId mockNewId;
  late _MockWatchDeliveryAreas mockWatchAreas;
  late _MockWatchAddresses mockWatchAddresses;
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

  setUp(() {
    mockNewId = _MockNewAddressId();
    mockWatchAreas = _MockWatchDeliveryAreas();
    mockWatchAddresses = _MockWatchAddresses();
    areas = StreamController();
    addresses = StreamController();
    when(() => mockNewId(uid)).thenReturn(newId);
    when(() => mockWatchAreas()).thenAnswer((_) => areas.stream);
    when(() => mockWatchAddresses(uid)).thenAnswer((_) => addresses.stream);
    bloc = AddressFormBloc(mockNewId, mockWatchAreas, mockWatchAddresses);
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

  Future<void> receiveAreas(List<DeliveryArea> list) {
    areas.add(ApiSuccess(list));
    return pumpEventQueue();
  }

  Future<void> receiveAddresses(List<Address> list) {
    addresses.add(ApiSuccess(AddressList(addresses: list, isFromServer: true)));
    return pumpEventQueue();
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
  });
}
