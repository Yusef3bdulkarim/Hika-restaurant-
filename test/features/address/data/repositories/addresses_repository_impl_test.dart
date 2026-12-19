import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/data/data_sources/addresses_remote_data_source.dart';
import 'package:hika_app/features/address/data/models/address_model.dart';
import 'package:hika_app/features/address/data/repositories/addresses_repository_impl.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddressesRemoteDataSource extends Mock
    implements AddressesRemoteDataSource {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code, [Object? details]) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code, details: details);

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

  // Errors that `save` and `delete` map the same way.
  final callErrors = <(String, TargetPlatform, Object, Failure)>[
    for (final (code, platform, failure) in <(String, TargetPlatform, Failure)>[
      ('unavailable', TargetPlatform.android, const NetworkFailure()),
      ('deadline-exceeded', TargetPlatform.android, const NetworkFailure()),
      ('unknown', TargetPlatform.iOS, const NetworkFailure()),
      ('unknown', TargetPlatform.android, const ServerFailure()),
      ('unauthenticated', TargetPlatform.android, const ServerFailure()),
      ('internal', TargetPlatform.android, const ServerFailure()),
      ('invalid-argument', TargetPlatform.android, const ServerFailure()),
      ('resource-exhausted', TargetPlatform.android, const RateLimitFailure()),
    ])
      (
        'the call fails with $code on ${platform.name}',
        platform,
        _callableError(code),
        failure,
      ),
    (
      'an unknown exception is thrown',
      TargetPlatform.android,
      Exception('unknown'),
      const ServerFailure(),
    ),
  ];

  group('save', () {
    const draft = AddressDraft(
      id: 'a1',
      label: OtherLabel('بيت جدتي'),
      areaId: 'downtown',
      description: 'شارع الجيش جنب المسجد الكبير',
      location: null,
    );

    void stubError(Object error) =>
        when(() => dataSource.save(any())).thenThrow(error);

    setUp(() => when(() => dataSource.save(any())).thenAnswer((_) async {}));

    test('should return success when the address is saved', () async {
      expect(await repository.save(draft), const ApiSuccess<void>(null));
    });

    test('should send the request of the draft and the old date', () async {
      await repository.save(draft, restoreCreatedAt: _createdAt);

      final request = verify(() => dataSource.save(captureAny()))
          .captured
          .single;
      expect(request, addressDraftToJson(draft, restoreCreatedAt: _createdAt));
    });

    for (final (reason, platform, error, failure) in callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        stubError(error);

        expect(await repository.save(draft), ApiFailure<void>(failure));
      });
    }

    for (final (fields, errors) in <(List<Object?>, Map<String, String>)>[
      (['description'], {'description': 'invalid'}),
      (['name'], {'name': 'invalid'}),
      (['description', 'name'], {'description': 'invalid', 'name': 'invalid'}),
    ]) {
      test('should return $errors when the server refuses $fields', () async {
        // With the map type the plugin gives on the phone.
        stubError(
          _callableError('invalid-argument', <String, dynamic>{
            'fields': fields,
          }),
        );

        expect(
          await repository.save(draft),
          ApiFailure<void>(ValidationFailure(errors)),
        );
      });
    }

    for (final (reason, errors) in const <(String, Map<String, String>)>[
      ('nameTaken', {'name': 'taken'}),
      ('areaMissing', {'area': 'missing'}),
      ('areaClosed', {'area': 'closed'}),
      ('limit', {'addresses': 'limit'}),
      ('profile', {'profile': 'missing'}),
    ]) {
      test('should return $errors when the reason is $reason', () async {
        stubError(_callableError('failed-precondition', {'reason': reason}));

        expect(
          await repository.save(draft),
          ApiFailure<void>(ValidationFailure(errors)),
        );
      });
    }

    for (final (code, details) in const <(String, Object?)>[
      ('invalid-argument', 'description'),
      ('invalid-argument', {'fields': 'description'}),
      ('invalid-argument', {'fields': <Object?>[]}),
      (
        'invalid-argument',
        {
          'fields': [5],
        },
      ),
      (
        'invalid-argument',
        {
          'fields': ['location'],
        },
      ),
      (
        'invalid-argument',
        {
          'fields': ['description', 'location'],
        },
      ),
      ('invalid-argument', {'reason': 'nameTaken'}),
      ('failed-precondition', null),
      ('failed-precondition', 'nameTaken'),
      ('failed-precondition', {'reason': 5}),
      ('failed-precondition', {'reason': 'blocked'}),
      (
        'failed-precondition',
        {
          'fields': ['name'],
        },
      ),
    ]) {
      test(
        'should return ServerFailure when $code comes with details $details',
        () async {
          stubError(_callableError(code, details));

          expect(
            await repository.save(draft),
            const ApiFailure<void>(ServerFailure()),
          );
        },
      );
    }

    test('should not hide a bug when an Error is thrown', () {
      stubError(StateError('bug'));

      expect(repository.save(draft), throwsStateError);
    });
  });

  group('delete', () {
    test('should return success when the address is deleted', () async {
      when(() => dataSource.delete('a1')).thenAnswer((_) async {});

      expect(await repository.delete('a1'), const ApiSuccess<void>(null));
    });

    for (final (reason, platform, error, failure) in callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        when(() => dataSource.delete('a1')).thenThrow(error);

        expect(await repository.delete('a1'), ApiFailure<void>(failure));
      });
    }

    test('should not hide a bug when an Error is thrown', () {
      when(() => dataSource.delete('a1')).thenThrow(StateError('bug'));

      expect(repository.delete('a1'), throwsStateError);
    });
  });
}
