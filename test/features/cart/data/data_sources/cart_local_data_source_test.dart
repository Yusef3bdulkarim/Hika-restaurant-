import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late CartLocalDataSource dataSource;

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = CartLocalDataSource(storage);
  });

  group('CartLocalDataSource', () {
    group('read', () {
      test('should return the value stored under cart_uid when read', () async {
        // Arrange
        final json = {'lines': <Object>[]};
        when(() => storage.readJson('cart_u1')).thenAnswer((_) async => json);

        // Act
        final result = await dataSource.read('u1');

        // Assert
        expect(result, same(json));
      });

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => storage.readJson('cart_u1')).thenAnswer((_) async => null);

        // Act
        final result = await dataSource.read('u1');

        // Assert
        expect(result, isNull);
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(() => storage.readJson('cart_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read('u1'), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test('should write the json under cart_uid when written', () async {
        // Arrange
        final json = {'lines': <Object>[]};
        when(() => storage.writeJson('cart_u1', json)).thenAnswer((_) async {});

        // Act
        await dataSource.write('u1', json);

        // Assert
        verify(() => storage.writeJson('cart_u1', json)).called(1);
      });

      test('should throw CacheException when storage write fails', () {
        // Arrange
        final json = {'lines': <Object>[]};
        when(() => storage.writeJson('cart_u1', json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write('u1', json), throwsA(isA<CacheException>()));
      });
    });

    group('remove', () {
      test('should remove cart_uid when removed', () async {
        // Arrange
        when(() => storage.remove('cart_u1')).thenAnswer((_) async {});

        // Act
        await dataSource.remove('u1');

        // Assert
        verify(() => storage.remove('cart_u1')).called(1);
      });

      test('should throw CacheException when storage remove fails', () {
        // Arrange
        when(() => storage.remove('cart_u1'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.remove('u1'), throwsA(isA<CacheException>()));
      });
    });
  });
}
