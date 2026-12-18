import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_pricing_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late CartPricingLocalDataSource dataSource;

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = CartPricingLocalDataSource(storage);
  });

  group('CartPricingLocalDataSource', () {
    group('read', () {
      test(
        'should return the value stored under pricing_uid when read',
        () async {
          // Arrange
          final json = {'useBalance': true};
          when(() => storage.readJson('pricing_u1'))
              .thenAnswer((_) async => json);

          // Act
          final result = await dataSource.read('u1');

          // Assert
          expect(result, same(json));
        },
      );

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => storage.readJson('pricing_u1'))
            .thenAnswer((_) async => null);

        // Act
        final result = await dataSource.read('u1');

        // Assert
        expect(result, isNull);
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(() => storage.readJson('pricing_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read('u1'), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test('should write the json under pricing_uid when written', () async {
        // Arrange
        final json = {'useBalance': true};
        when(() => storage.writeJson('pricing_u1', json))
            .thenAnswer((_) async {});

        // Act
        await dataSource.write('u1', json);

        // Assert
        verify(() => storage.writeJson('pricing_u1', json)).called(1);
      });

      test('should throw CacheException when storage write fails', () {
        // Arrange
        final json = {'useBalance': true};
        when(() => storage.writeJson('pricing_u1', json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write('u1', json), throwsA(isA<CacheException>()));
      });
    });

    group('remove', () {
      test('should remove pricing_uid when removed', () async {
        // Arrange
        when(() => storage.remove('pricing_u1')).thenAnswer((_) async {});

        // Act
        await dataSource.remove('u1');

        // Assert
        verify(() => storage.remove('pricing_u1')).called(1);
      });

      test('should throw CacheException when storage remove fails', () {
        // Arrange
        when(() => storage.remove('pricing_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.remove('u1'), throwsA(isA<CacheException>()));
      });
    });
  });
}
