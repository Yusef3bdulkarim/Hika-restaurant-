import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/checkout/data/data_sources/sent_order_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late SentOrderLocalDataSource dataSource;

  final json = <String, dynamic>{
    'id': 'order-1',
    'cart': {'lines': <Object>[]},
  };

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = SentOrderLocalDataSource(storage);
  });

  group('SentOrderLocalDataSource', () {
    group('read', () {
      test(
        'should return the value stored under sent_order_uid when read',
        () async {
          // Arrange
          when(() => storage.readJson('sent_order_u1'))
              .thenAnswer((_) async => json);

          // Act
          final result = await dataSource.read('u1');

          // Assert
          expect(result, same(json));
        },
      );

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => storage.readJson('sent_order_u1'))
            .thenAnswer((_) async => null);

        // Act
        final result = await dataSource.read('u1');

        // Assert
        expect(result, isNull);
      });

      test('should read another key when the uid differs', () async {
        // Arrange
        final other = <String, dynamic>{'id': 'order-2'};
        when(() => storage.readJson('sent_order_u1'))
            .thenAnswer((_) async => json);
        when(() => storage.readJson('sent_order_u2'))
            .thenAnswer((_) async => other);

        // Act
        final result = await dataSource.read('u2');

        // Assert
        expect(result, same(other));
        verifyNever(() => storage.readJson('sent_order_u1'));
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(() => storage.readJson('sent_order_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read('u1'), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test('should write the json under sent_order_uid when written', () async {
        // Arrange
        when(() => storage.writeJson('sent_order_u1', json))
            .thenAnswer((_) async {});

        // Act
        await dataSource.write('u1', json);

        // Assert
        verify(() => storage.writeJson('sent_order_u1', json)).called(1);
      });

      test('should throw CacheException when storage write fails', () {
        // Arrange
        when(() => storage.writeJson('sent_order_u1', json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write('u1', json), throwsA(isA<CacheException>()));
      });
    });

    group('remove', () {
      test('should remove sent_order_uid when removed', () async {
        // Arrange
        when(() => storage.remove('sent_order_u1')).thenAnswer((_) async {});

        // Act
        await dataSource.remove('u1');

        // Assert
        verify(() => storage.remove('sent_order_u1')).called(1);
      });

      test('should throw CacheException when storage remove fails', () {
        // Arrange
        when(() => storage.remove('sent_order_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.remove('u1'), throwsA(isA<CacheException>()));
      });
    });
  });
}
