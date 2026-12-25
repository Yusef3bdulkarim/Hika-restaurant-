import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/orders/data/data_sources/kept_transfer_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late KeptTransferLocalDataSource dataSource;

  final json = <String, dynamic>{
    'orderId': 'order-1',
    'picture': null,
    'file': null,
    'sender': '',
  };

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = KeptTransferLocalDataSource(storage);
  });

  group('KeptTransferLocalDataSource', () {
    group('read', () {
      test(
        'should return the value stored under waiting_transfer_uid when read',
        () async {
          // Arrange
          when(() => storage.readJson('waiting_transfer_u1'))
              .thenAnswer((_) async => json);

          // Act
          final result = await dataSource.read('u1');

          // Assert
          expect(result, same(json));
        },
      );

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => storage.readJson('waiting_transfer_u1'))
            .thenAnswer((_) async => null);

        // Act
        final result = await dataSource.read('u1');

        // Assert
        expect(result, isNull);
      });

      test('should read another key when the uid differs', () async {
        // Arrange
        final other = <String, dynamic>{'orderId': 'order-2'};
        when(() => storage.readJson('waiting_transfer_u1'))
            .thenAnswer((_) async => json);
        when(() => storage.readJson('waiting_transfer_u2'))
            .thenAnswer((_) async => other);

        // Act
        final result = await dataSource.read('u2');

        // Assert
        expect(result, same(other));
        verifyNever(() => storage.readJson('waiting_transfer_u1'));
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(() => storage.readJson('waiting_transfer_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read('u1'), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test(
        'should write the json under waiting_transfer_uid when written',
        () async {
          // Arrange
          when(() => storage.writeJson('waiting_transfer_u1', json))
              .thenAnswer((_) async {});

          // Act
          await dataSource.write('u1', json);

          // Assert
          verify(() => storage.writeJson('waiting_transfer_u1', json))
              .called(1);
        },
      );

      test('should throw CacheException when storage write fails', () {
        // Arrange
        when(() => storage.writeJson('waiting_transfer_u1', json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write('u1', json), throwsA(isA<CacheException>()));
      });
    });

    group('remove', () {
      test('should remove waiting_transfer_uid when removed', () async {
        // Arrange
        when(() => storage.remove('waiting_transfer_u1'))
            .thenAnswer((_) async {});

        // Act
        await dataSource.remove('u1');

        // Assert
        verify(() => storage.remove('waiting_transfer_u1')).called(1);
      });

      test('should throw CacheException when storage remove fails', () {
        // Arrange
        when(() => storage.remove('waiting_transfer_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.remove('u1'), throwsA(isA<CacheException>()));
      });
    });
  });
}
