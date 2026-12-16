import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/menu/data/data_sources/recent_searches_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late RecentSearchesLocalDataSource dataSource;

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = RecentSearchesLocalDataSource(storage);
  });

  void stubStored(Object? json) {
    when(
      () => storage.readJson('recentSearches'),
    ).thenAnswer((_) async => json);
  }

  group('RecentSearchesLocalDataSource', () {
    group('read', () {
      test(
        'should return the stored list in order when a list of strings is '
        'stored',
        () async {
          // Arrange
          stubStored(<dynamic>['بيتزا', 'فطير مشلتت']);

          // Act
          final result = await dataSource.read();

          // Assert
          expect(result, ['بيتزا', 'فطير مشلتت']);
        },
      );

      test('should return an empty list when nothing is stored', () async {
        // Arrange
        stubStored(null);

        // Act
        final result = await dataSource.read();

        // Assert
        expect(result, isEmpty);
      });

      test('should return an empty list when an empty list is stored', () async {
        // Arrange
        stubStored(<dynamic>[]);

        // Act
        final result = await dataSource.read();

        // Assert
        expect(result, isEmpty);
      });

      test('should throw CacheException when the stored value is not a list', () {
        // Arrange
        stubStored(<String, dynamic>{'recent': <dynamic>[]});

        // Act + Assert
        expect(dataSource.read(), throwsA(isA<CacheException>()));
      });

      test('should throw CacheException when an entry is not a string', () {
        // Arrange
        stubStored(<dynamic>['بيتزا', 7]);

        // Act + Assert
        expect(dataSource.read(), throwsA(isA<CacheException>()));
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(
          () => storage.readJson('recentSearches'),
        ).thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read(), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test('should write the list under recentSearches when written', () async {
        // Arrange
        const recent = ['بيتزا', 'فطير مشلتت'];
        when(
          () => storage.writeJson('recentSearches', recent),
        ).thenAnswer((_) async {});

        // Act
        await dataSource.write(recent);

        // Assert
        verify(() => storage.writeJson('recentSearches', recent)).called(1);
      });

      test('should throw CacheException when storage write fails', () {
        // Arrange
        const recent = ['بيتزا'];
        when(
          () => storage.writeJson('recentSearches', recent),
        ).thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write(recent), throwsA(isA<CacheException>()));
      });
    });
  });
}
