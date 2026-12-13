import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:hika_app/features/favorites/domain/usecases/watch_is_favorite.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavoritesRepository extends Mock implements FavoritesRepository {}

void main() {
  late _MockFavoritesRepository mockRepository;
  late WatchIsFavorite useCase;

  setUp(() {
    mockRepository = _MockFavoritesRepository();
    useCase = WatchIsFavorite(mockRepository);
  });

  group('WatchIsFavorite', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      const results = <ApiResult<bool>>[
        ApiSuccess(true),
        ApiSuccess(false),
        ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchIsFavorite('u1', 'i1'))
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase(uid: 'u1', itemId: 'i1').toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchIsFavorite('u1', 'i1')).called(1);
    });
  });
}
