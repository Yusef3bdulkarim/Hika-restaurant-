import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/menu/domain/repositories/recent_searches_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/load_recent_searches.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecentSearchesRepository extends Mock
    implements RecentSearchesRepository {}

void main() {
  late _MockRecentSearchesRepository mockRepository;
  late LoadRecentSearches useCase;

  setUp(() {
    mockRepository = _MockRecentSearchesRepository();
    useCase = LoadRecentSearches(mockRepository);
  });

  group('LoadRecentSearches', () {
    test('should return the saved list when the load succeeds', () async {
      // Arrange
      when(() => mockRepository.load())
          .thenAnswer((_) async => const ApiSuccess(['بيتزا', 'فطير']));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiSuccess(['بيتزا', 'فطير']));
      verify(() => mockRepository.load()).called(1);
    });

    test('should return the failure when the load fails', () async {
      // Arrange
      when(() => mockRepository.load())
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase(const NoParams());

      // Assert
      expect(result, const ApiFailure<List<String>>(CacheFailure()));
    });
  });
}
