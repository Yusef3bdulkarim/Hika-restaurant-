import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/data/data_sources/addresses_remote_data_source.dart';
import 'package:hika_app/features/address/data/repositories/addresses_repository_impl.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRemoteDataSource extends Mock
    implements AddressesRemoteDataSource {}

const _uid = 'u1';
final _createdAt = DateTime.utc(2026, 12, 20, 9, 30);

AddressDoc _doc(String id) => (
  id: id,
  data: {
    'label': 'home',
    'name': null,
    'areaId': 'downtown',
    'description': 'شارع الجيش جنب المسجد الكبير',
    'location': null,
    'createdAt': _createdAt,
  },
);

Address _address(String id) => Address(
  id: id,
  label: const HomeLabel(),
  areaId: 'downtown',
  description: 'شارع الجيش جنب المسجد الكبير',
  location: null,
  createdAt: _createdAt,
);

AddressesRaw _raw(List<AddressDoc> addresses, {bool fromCache = false}) =>
    (addresses: addresses, fromCache: fromCache);

ApiResult<AddressList> _success(
  List<Address> addresses, {
  bool isFromServer = true,
}) => ApiSuccess(AddressList(addresses: addresses, isFromServer: isFromServer));

void main() {
  late _MockAddressesRemoteDataSource dataSource;
  late AddressesRepositoryImpl repository;

  setUp(() {
    dataSource = _MockAddressesRemoteDataSource();
    repository = AddressesRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<AddressList>>> collect(Stream<AddressesRaw> source) {
    when(() => dataSource.watchAddresses(_uid)).thenAnswer((_) => source);
    return repository.watchAddresses(_uid).toList();
  }

  group('watchAddresses', () {
    test('should keep the order of the docs', () async {
      final values = await collect(Stream.value(_raw([_doc('b'), _doc('a')])));

      expect(values, [
        _success([_address('b'), _address('a')]),
      ]);
    });

    test(
      'should emit the same addresses again when the server confirms them',
      () async {
        final values = await collect(
          Stream.fromIterable([
            _raw([_doc('a')], fromCache: true),
            _raw([_doc('a')]),
          ]),
        );

        expect(values, [
          _success([_address('a')], isFromServer: false),
          _success([_address('a')]),
        ]);
      },
    );

    final badDocs = <(String, AddressDoc)>[
      (
        'a value is not allowed',
        (id: 'bad', data: {..._doc('bad').data, 'label': 'office'}),
      ),
      (
        'a required field is missing',
        (id: 'bad', data: {..._doc('bad').data}..remove('createdAt')),
      ),
    ];
    for (final (reason, badDoc) in badDocs) {
      test('should leave only that doc out when $reason', () async {
        final values = await collect(Stream.value(_raw([badDoc, _doc('a')])));

        expect(values, [
          _success([_address('a')]),
        ]);
      });
    }

    test(
      'should emit NetworkFailure when there are none and it is from cache',
      () async {
        final values = await collect(Stream.value(_raw([], fromCache: true)));

        expect(values, const [ApiFailure<AddressList>(NetworkFailure())]);
      },
    );

    test(
      'should emit an empty list when there are none and it is from server',
      () async {
        final values = await collect(Stream.value(_raw([])));

        expect(values, [_success([])]);
      },
    );

    test(
      'should emit the mapped failure when a Firebase error arrives',
      () async {
        final values = await collect(
          Stream.error(
            FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            ),
          ),
        );

        expect(values, const [ApiFailure<AddressList>(PermissionFailure())]);
      },
    );

    test('should emit ServerFailure when an unknown error arrives', () async {
      final values = await collect(Stream.error(StateError('boom')));

      expect(values, const [ApiFailure<AddressList>(ServerFailure())]);
    });
  });

  group('newId', () {
    test('should return the id of the data source', () {
      when(() => dataSource.newId(_uid)).thenReturn('new-id');

      expect(repository.newId(_uid), 'new-id');
    });
  });
}
