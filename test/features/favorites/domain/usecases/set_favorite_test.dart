import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:hika_app/features/favorites/domain/usecases/set_favorite.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavoritesRepository extends Mock implements FavoritesRepository {}

void main() {
  late _MockFavoritesRepository mockRepository;
  late SetFavorite useCase;

  setUp(() {
    mockRepository = _MockFavoritesRepository();
    useCase = SetFavorite(mockRepository);
  });

  group('SetFavorite', () {
    test('should return the repository success when called', () async {
      // Arrange
      when(() => mockRepository.setFavorite('u1', 'i1', on: true))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((uid: 'u1', itemId: 'i1', on: true));

      // Assert
      expect(result, isA<ApiSuccess<void>>());
      verify(() => mockRepository.setFavorite('u1', 'i1', on: true)).called(1);
    });

    test('should return the repository failure when the write fails', () async {
      // Arrange
      when(() => mockRepository.setFavorite('u1', 'i1', on: false))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      final result = await useCase((uid: 'u1', itemId: 'i1', on: false));

      // Assert
      expect(result, const ApiFailure<void>(NetworkFailure()));
      verify(() => mockRepository.setFavorite('u1', 'i1', on: false)).called(1);
    });
  });
}
