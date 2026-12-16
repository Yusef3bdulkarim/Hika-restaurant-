import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/menu/data/data_sources/recent_searches_local_data_source.dart';
import 'package:hika_app/features/menu/data/repositories/recent_searches_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecentSearchesLocalDataSource extends Mock
    implements RecentSearchesLocalDataSource {}

void main() {
  late _MockRecentSearchesLocalDataSource dataSource;
  late RecentSearchesRepositoryImpl repository;

  const recent = ['بيتزا', 'فطير مشلتت'];

  setUp(() {
    dataSource = _MockRecentSearchesLocalDataSource();
    repository = RecentSearchesRepositoryImpl(dataSource);
  });

  group('RecentSearchesRepositoryImpl', () {
    group('load', () {
      test('should return the stored list when the read succeeds', () async {
        // Arrange
        when(() => dataSource.read()).thenAnswer((_) async => recent);

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiSuccess<List<String>>(recent));
      });

      test('should return CacheFailure when the read throws', () async {
        // Arrange
        when(
          () => dataSource.read(),
        ).thenAnswer((_) async => throw const CacheException('disk error'));

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiFailure<List<String>>(CacheFailure()));
      });
    });

    group('save', () {
      test('should write the list when saved', () async {
        // Arrange
        when(() => dataSource.write(recent)).thenAnswer((_) async {});

        // Act
        final result = await repository.save(recent);

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.write(recent)).called(1);
      });

      test('should return CacheFailure when the write throws', () async {
        // Arrange
        when(
          () => dataSource.write(recent),
        ).thenAnswer((_) async => throw const CacheException('disk error'));

        // Act
        final result = await repository.save(recent);

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });
}
