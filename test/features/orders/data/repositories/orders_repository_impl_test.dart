import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/data/data_sources/orders_remote_data_source.dart';
import 'package:hika_app/features/orders/data/models/order_model.dart';
import 'package:hika_app/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:mocktail/mocktail.dart';

class _MockOrdersRemoteDataSource extends Mock
    implements OrdersRemoteDataSource {}

const _id = 'order-1';

// The fixture keeps instants as ISO strings. The data source gives the model
// DateTime values, so the loader turns the strings under the instant keys
// into DateTime first, as the model test does.
const _instantKeys = {'createdAt', 'expectedAt', 'from', 'to'};

Object? _withDates(Object? json) => switch (json) {
  final Map<String, dynamic> map => <String, dynamic>{
    for (final MapEntry(:key, :value) in map.entries)
      key: value is String && _instantKeys.contains(key)
          ? DateTime.parse(value)
          : _withDates(value),
  },
  final List<Object?> list => [for (final value in list) _withDates(value)],
  _ => json,
};

Map<String, dynamic> _cashDoc() => _withDates(
  jsonDecode(File('test/fixtures/orders/cash.json').readAsStringSync()),
) as Map<String, dynamic>;

OrderDoc _doc(Map<String, dynamic>? data, {bool fromCache = false}) =>
    (exists: data != null, data: data, fromCache: fromCache);

void main() {
  late _MockOrdersRemoteDataSource dataSource;
  late OrdersRepositoryImpl repository;

  setUp(() {
    dataSource = _MockOrdersRemoteDataSource();
    repository = OrdersRepositoryImpl(dataSource);
  });

  Future<List<ApiResult<Order>>> collect(Stream<OrderDoc> source) {
    when(() => dataSource.watchOrder(_id)).thenAnswer((_) => source);
    return repository.watchOrder(_id).toList();
  }

  group('watchOrder', () {
    test('should emit the order when the doc is there', () async {
      final doc = _cashDoc();

      final values = await collect(Stream.value(_doc(doc)));

      expect(values, [ApiSuccess(orderFromJson(_id, doc))]);
    });

    test('should emit the order again when its status changes', () async {
      final received = _cashDoc();
      final preparing = _cashDoc()..['status'] = 'preparing';

      final values = await collect(
        Stream.fromIterable([_doc(received), _doc(preparing)]),
      );

      expect(
        [for (final value in values) (value as ApiSuccess<Order>).data.status],
        [OrderStatus.received, OrderStatus.preparing],
      );
    });

    test(
      'should emit NetworkFailure when the doc is missing from the cache',
      () async {
        final values = await collect(Stream.value(_doc(null, fromCache: true)));

        expect(values, const [ApiFailure<Order>(NetworkFailure())]);
      },
    );

    test(
      'should emit NotFoundFailure when the doc is missing on the server',
      () async {
        final values = await collect(Stream.value(_doc(null)));

        expect(values, const [ApiFailure<Order>(NotFoundFailure())]);
      },
    );

    final badDocs = <(String, Map<String, dynamic>)>[
      ('the status is unknown', _cashDoc()..['status'] = 'lost'),
      ('a required field is missing', _cashDoc()..remove('number')),
      ('a field has the wrong type', _cashDoc()..['number'] = '1001'),
      (
        'a line has a quantity outside the cart rules',
        _cashDoc()
          ..['lines'] = [
            {
              ...(_cashDoc()['lines'] as List<Object?>).first
                  as Map<String, dynamic>,
              'qty': 21,
            },
          ],
      ),
    ];
    for (final (reason, badDoc) in badDocs) {
      test('should emit ServerFailure when $reason', () async {
        final values = await collect(Stream.value(_doc(badDoc)));

        expect(values, const [ApiFailure<Order>(ServerFailure())]);
      });
    }

    test('should go on to the next good doc after a bad one', () async {
      final good = _cashDoc();

      final values = await collect(
        Stream.fromIterable([_doc(_cashDoc()..remove('number')), _doc(good)]),
      );

      expect(values, [
        const ApiFailure<Order>(ServerFailure()),
        ApiSuccess(orderFromJson(_id, good)),
      ]);
    });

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

        expect(values, const [ApiFailure<Order>(PermissionFailure())]);
      },
    );

    test('should emit ServerFailure when an unknown error arrives', () async {
      final values = await collect(Stream.error(Exception('boom')));

      expect(values, const [ApiFailure<Order>(ServerFailure())]);
    });
  });

  group('exists', () {
    test('should return true when the order is on the server', () async {
      when(() => dataSource.exists(_id)).thenAnswer((_) async => true);

      expect(await repository.exists(_id), const ApiSuccess(true));
    });

    test('should return false when the order is not on the server', () async {
      when(() => dataSource.exists(_id)).thenAnswer((_) async => false);

      expect(await repository.exists(_id), const ApiSuccess(false));
    });

    test('should return NetworkFailure when the phone is offline', () async {
      when(() => dataSource.exists(_id)).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      expect(
        await repository.exists(_id),
        const ApiFailure<bool>(NetworkFailure()),
      );
    });

    test(
      'should return the mapped failure when another Firebase error arrives',
      () async {
        when(() => dataSource.exists(_id)).thenThrow(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );

        expect(
          await repository.exists(_id),
          const ApiFailure<bool>(PermissionFailure()),
        );
      },
    );

    test(
      'should return ServerFailure when an unknown exception is thrown',
      () async {
        when(() => dataSource.exists(_id)).thenThrow(Exception('boom'));

        expect(
          await repository.exists(_id),
          const ApiFailure<bool>(ServerFailure()),
        );
      },
    );

    test('should not hide a bug when an Error is thrown', () {
      when(() => dataSource.exists(_id)).thenThrow(StateError('bug'));

      expect(repository.exists(_id), throwsStateError);
    });
  });
}
